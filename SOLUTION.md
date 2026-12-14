# Super Pixel: Solution Notes

A multi-tenant Rails app that receives leads from a single embeddable pixel,
runs them through the enabled detection layers, combines the layer voices into
one verdict, charges credits for the work, and issues a verifiable consent
certificate. The demo landing page is wired to the real backend over SSE.

The short version of the design: a lead is the input, a verification is the run,
a layer result is one voice in that run, a consensus policy is the rulebook, and
a certificate is the verifiable output. Everything else hangs off those five ideas.

---

## 1. How to run

### Prerequisites

- Ruby 4.0.10 (see `.ruby-version`)
- PostgreSQL running locally
- Redis running locally (Sidekiq uses it for the verification queue)

### Setup

```bash
bundle install
# start Postgres and Redis however you normally do, for example:
#   brew services start postgresql
#   brew services start redis
bin/rails db:prepare      # creates super_pixel_development and loads the schema
bin/rails db:seed         # loads mock-data/ into the database
bin/dev                  # web + Tailwind + Sidekiq (Foreman, from Procfile.dev)
```

`bin/dev` defaults to port 3000. Open <http://localhost:3000>.

### What you land on

- Guest root is the demo landing page: a solar quote form with the Super Pixel
  embedded and a live activity panel on the right.
- Sign in at <http://localhost:3000/users/sign_in> for the CRM, pixels, credits,
  and (as super admin) the platform dashboard.
- Submitting the demo form posts a real visit and lead to the seeded SolarPro
  pixel (`px_9f2a01`), queues a verification, and streams the real layer results
  back into the panel.

### Seed users

All seeded users share the password `Password123!`.

| Role | Email |
|---|---|
| super_admin | admin@catchingconsent.example |
| account_admin (SolarPro) | dana@solarpro.example |
| account_admin (Medicare Edge) | priya@medicareedge.example |
| account_admin (AutoInsure) | chris@autoinsure.example |
| member (SolarPro) | luis@solarpro.example |
| member (Medicare Edge) | tom@medicareedge.example |

### Seeded leads

The 12 mock leads are imported and verified at seed time. `db:seed` runs the
pipeline for every unverified lead, so the CRM opens with real verdicts and
statuses already filled in. You can still open a lead, or submit the demo form,
to watch a fresh one go through the pipeline end to end.

### Tests

```bash
bundle exec rspec
bin/rubocop
bin/brakeman
bin/bundler-audit
```

The suite covers the consensus engine, the mock lead scenarios, credit charge
and refund, tenant isolation, certificate digests, the SSE event formatting, the
pixel ingestion endpoints, and the authorization boundaries.

---

## 2. Data model

### Shape

```
Account (tenant root)
  |-- User                (role: super_admin | account_admin | member)
  |-- AccountLayer -------- Layer      (what this account pays for)
  |-- Pixel
  |     |-- PixelLayer --- Layer      (per-pixel switch, empty means inherit account)
  |     |-- Visit                     (pixel session, one per session_id)
  |     |-- Lead
  |           |-- Verification        (one run; policy snapshot, score, verdict)
  |           |     |-- LayerResult   (one per layer key: state, outcome, points)
  |           |     |-- ConsentCertificate
  |           |-- Activity            (timeline rows, also the SSE event log)
  |           |-- CreditTransaction   (charge, refund, grant, adjustment)
  |-- CrmRecord                       (buyer's existing records, for duplicates)
  |-- ConsensusPolicy                 (weights, hard stops, thresholds, fail modes)
```

### The models

| Model | Why it exists |
|---|---|
| `Account` | Tenant root. Owns plan, status, credit counters, burn rate. Every tenant-scoped row points here. |
| `User` | Devise user. `role` is an enum. `account_id` is required unless the user is a super admin (also a DB check constraint). |
| `Layer` | Catalog of detection modules: `key`, `name`, `credit_cost`, `active`. Global, not per tenant. |
| `AccountLayer` | Join between account and layer with an `enabled` flag. This is the account's subscription to a voice. |
| `Pixel` | A buyer's embeddable pixel: `public_id` (`px_...`), name, allowed domains, active. |
| `PixelLayer` | Per-pixel switch on top of the account subscription. If a pixel has no rows, it inherits the account's enabled layers. |
| `Visit` | One pixel session: `session_id` (unique), page URL, referrer, IP, user agent, start time. Used to compare visit IP with submit IP. |
| `Lead` | One submitted lead: PII, landing page, dwell time, consent fields, TrustedForm URL, status. Belongs to one account and one pixel. |
| `Verification` | One verification run of one lead. Holds the policy snapshot, status, verdict, score, reason codes, summary, credits charged, timestamps. |
| `LayerResult` | One layer's voice inside a run: `layer_key`, `state`, `outcome`, `weight`, `points`, detail, raw payload. Unique per `(verification, layer_key)`. |
| `CrmRecord` | A record already in the buyer's CRM, per account. Used only for duplicate detection. |
| `ConsensusPolicy` | Per-account rulebook stored as `config` jsonb: weights, hard stops, thresholds, fail modes. |
| `ConsentCertificate` | The output document: serial number, SHA256 digest, full JSON payload, issued time, status. |
| `Activity` | Append-only timeline row per account: event kind, initiator, result, message, payload, optionally tied to a lead and verification. Powers the activity pages and the SSE stream. |
| `CreditTransaction` | Ledger row per balance change: kind (`charge`, `refund`, `grant`, `adjustment`), amount, `balance_after`, description. |

IDs that buyers see are public strings (`acct_...`, `px_...`, `L-...`,
`u_...`, `crm_...`) generated by the `PubliclyIdentifiable` concern. The pixel
API returns the public lead token, not the integer id. Authenticated CRM URLs
still use integer ids, guarded by Pundit and tenant scoping.

### Where a verification run lives

A run is a single `Verification` row. It is created when a lead is processed,
and it owns:

- the policy snapshot taken at the start (`policy_snapshot`), so a later policy
  edit cannot rewrite the history of an old decision,
- the lifecycle (`pending`, `running`, `completed`, `failed`, `on_hold`),
- the decision (`verdict`, `score`, `reason_codes`, `summary`),
- the credit charge (`credits_charged`),
- its `LayerResult` children, one per layer key,
- its `ConsentCertificate`, issued only after a completed run.

A lead can have many verifications over its lifetime (a retried job creates a
new one). The CRM shows the latest one. The certificate is tied to the
verification that produced it.

### The three layer states, plus two failure states

`LayerResult` has two separate enums. `state` answers "what happened to the
call", `outcome` answers "what did it say".

| State | Meaning | Outcome | Counted by the engine? |
|---|---|---|---|
| `not_enabled` | The account has not bought this layer, or the pixel turned it off. No call was made. | `skipped` | No |
| `not_applicable` | The layer ran but does not apply to this lead (for example, no voice sample). | `skipped` | No |
| `succeeded` | The layer ran and returned a usable verdict. | `passed`, `warning`, or `failed` | Yes |
| `errored` | The layer raised during the call. | `unknown` | Depends on fail mode |
| `unavailable` | The layer answered but with nothing usable. | `unknown` | Depends on fail mode |

Keeping `state` and `outcome` apart is deliberate. "Did not run" is not the
same as "ran and said no", and neither is the same as "ran and broke". The
certificate records both fields per layer, so a buyer can see exactly which
voices were absent and why.

---

## 3. Consensus engine

### Hard stops vs weighted signals

Most layers are opinions. A few are gates where the answer is legally or
factually decisive.

Hard stops (a `failed` outcome on one of these forces REJECT and score 0):

- `blacklist_alliance`: confirmed TCPA litigator.
- `dnc`: number is on DNC or the internal list, or the callback window is
  closed. If you cannot legally call it, you should not buy it.
- `trustedform`: certificate mismatch or expired. Consent cannot be proven.
- `duplicate_detection`: exact duplicate (same phone and email).
- `anura`: confirmed bot, malware, or human fraud farm.
- `voice`: reused voice actor or synthetic voice.

Weighted signals (they move the score and can force REVIEW, but do not reject
alone): VPN or proxy signals, phone provider disagreement, email deliverability
disagreement, enrichment disagreement, and the "suspect" versions of Anura and
Blacklist Alliance.

The line is intent. A hard stop means "this lead is unsafe or unprovable". A
weighted signal means "something looks off, a human should look". A suspect
litigator is worrying but not confirmed, so it is a warning, not a stop. That
distinction is the whole product.

### From voices to a verdict

For each result that is not `not_enabled` or `not_applicable`:

```
weight  = policy weight for the layer key
points  = weight        if outcome is passed
        = weight * 0.5  if outcome is warning
        = 0             if outcome is failed
score   = points_total / weight_total * 100   (0 if weight_total is 0)
score   = 0                                  (if any hard stop fired)
```

Then:

```
if any hard stop:                       REJECT
elsif weight_total == 0:                REVIEW   (reason: no_applicable_layers)
elsif score >= 80 and no blocking signal: ACCEPT
elsif score >= 40:                      REVIEW
else:                                  REJECT
```

A "blocking signal" is any failed non-hard-stop, any fail-closed layer, or any
warning not listed in `non_blocking_warnings`. That rule matters: a lead at 96
with one warning is REVIEW, not ACCEPT. The score says how much agreement there
is. The blocking rule says agreement is not enough when someone raised a hand.
Duplicate detection is non-blocking by default, so a soft duplicate stays a
visible warning but does not stop ACCEPT.

Default weights: TrustedForm, Blacklist, and DNC 20 each; Anura and Duplicate 15;
VPN, Phone, Email, and Voice 10; Enrichment 5. The score is normalized by the
weight total, so a stack with more layers does not silently move the thresholds.

The decision object also carries reason codes (`hard_stop:dnc`,
`warning:duplicate_detection`, `fail_open:enrichment`, and so on), a one-line
summary, and the per-layer score rows. Those are persisted on the verification
and copied into the certificate.

### Thresholds

80 to accept, 40 to review, below 40 rejects. ACCEPT needs both a high score and
no open question. REVIEW is the honest middle: the lead may be fine, but a
person should decide. REJECT is either a hard stop or weak consensus.

### Fail-open vs fail-closed

When a layer errors or is unavailable, the policy decides:

- Fail closed: the layer keeps its weight, earns 0 points, and adds
  `fail_closed:<key>`. The score drops and ACCEPT is blocked.
- Fail open: the layer is recorded with weight 0. It neither helps nor hurts,
  and the reason code `fail_open:<key>` makes the absence visible.

Defaults: TrustedForm, DNC, Blacklist, Phone, Email, and Duplicate fail closed
(consent and legal gates should not pass because a vendor was down). Enrichment
and Voice fail open (they add value but are not gates).

### Policy is data, stored in the database

Each account has one or more `ConsensusPolicy` rows. `config` is jsonb, merged
over `DEFAULT_CONFIG` at read time. A buyer can, without a deploy:

- add `blacklist_alliance` to `hard_stop_warnings` (treat a suspected
  litigator as a stop),
- change a weight or a threshold,
- flip a layer from fail-closed to fail-open.

The merged config is snapshotted onto each verification when the run starts, so
policy changes only affect future runs. Today this is edited at the database or
console level; there is no policy editor UI yet.

### Against the 12 seed leads

The engine is not hardcoded to the hints. Running the seed set produces:

- L-1001 clean: all pass, ACCEPT.
- L-1002 bot signals: Anura fails, hard stop, REJECT, score 0.
- L-1003 VPN mask: VPN warning, high score, but the warning blocks ACCEPT, so
  REVIEW.
- L-1004 exact duplicate in the Medicare Edge CRM: Duplicate fails, hard stop,
  REJECT.
- L-1005 confirmed litigator: Blacklist fails, hard stop, REJECT.
- L-1006 DNC listed: DNC fails, hard stop, REJECT.
- L-1007 phone providers disagree: Phone warning, REVIEW.
- L-1008 both email providers say undeliverable: Email warning, REVIEW.
- L-1009 fraud signals: Anura fraud-farm signal, hard stop, REJECT.
- L-1010 TrustedForm mismatch or expired: TrustedForm fails, hard stop, REJECT.
- L-1011 enrichment sources disagree plus a suspected litigator: two warnings,
  REVIEW.
- L-1012 clean but a soft duplicate (same phone, different email): Duplicate
  warning, non-blocking, ACCEPT.

L-1012 deserves a note. The hint says ACCEPT and the engine now matches it. The
soft duplicate stays on the record as `warning:duplicate_detection`, and the
policy can flip it back to blocking if a buyer wants hard review for possible
duplicates.

---

## 4. Multi-tenancy and authorization

Tenant isolation is enforced at the query layer, not in views.

- `acts_as_tenant` is configured with `require_tenant = true`. Tenant-scoped
  models (`Lead`, `Verification`, `ConsentCertificate`, `ConsensusPolicy`,
  `Activity`, `CreditTransaction`, `Pixel`, `Visit`, `CrmRecord`) get a default
  scope on `account_id`. Forgetting to set a tenant raises instead of returning
  all rows.
- `ApplicationController` sets the tenant from `current_user.account` for
  account users. Super admins have no tenant set in the normal flow.
- Pundit policies enforce role and ownership. `LeadPolicy#show?` allows a super
  admin or a user whose `account_id` matches the record. `PixelPolicy#create?`
  requires `account_admin` or `super_admin`. `AccountPolicy` is super-admin
  only.
- Policy scopes decide cross-account reads. For normal users `scope.all`
  resolves inside the tenant, so it can only return their account's rows. For
  super admins it resolves unscoped.
- Destructive and record-level actions load through `policy_scope(...).find` or
  `pixel.leads.find`, so a member of account A asking for account B's lead by id
  gets a 404 or a not-authorized response, not data.
- Super-admin cross-account pages are explicit: they wrap the query in
  `ActsAsTenant.without_tenant` (leads index, pixels index, admin accounts), and
  show pages set the tenant to the record's account after loading it. There is
  no ambient "see everything" mode.
- Sidekiq Web is mounted only for super admins.
- The public pixel endpoints are unauthenticated but scoped by the pixel's
  `public_id`: the pixel is looked up without a tenant, then the tenant is set
  from `pixel.account`, and leads are created through `@pixel.leads`. A pixel id
  can only write into its own account.

Roles come from Devise plus the `role` enum on `User`: `super_admin` (platform
operator, no account), `account_admin` (manages their account, pixels and
settings), `member` (day to day: leads, activity, certificates).

---

## 5. Credit accounting

### What a run costs

A run costs the sum of the credit cost of the layers that actually ran
(`succeeded` or `errored`), with a minimum of 1. Reasons:

- Layers that were not enabled or not applicable did no vendor work, so they
  cost nothing.
- A failed layer still did work (the vendor call happened), so it still costs.
- The minimum of 1 means even a run with nothing applicable is not free. It
  still produced a decision, a record, and activity.
- Cost follows vendor cost, so a fuller stack burns credits faster. SolarPro
  with 9 modules costs 17 per full run; Medicare Edge with all 10 costs 22;
  AutoInsure with 5 costs 8.

### Reserve, then settle

1. Estimate: sum the credit costs of the account's enabled layers, minimum 1.
2. Reserve: inside `account.with_lock` (a row lock), check
   `credits_remaining >= estimate`, decrement the balance, increment the cycle
   usage, and write a `charge` transaction with `balance_after`. A unique index
   on `(verification_id, kind)` makes a double charge impossible.
3. Run the layers and decide.
4. Refund: if the actual cost is lower than the estimate, add the difference
   back under the same lock and write a `refund` transaction. Set
   `credits_charged` to the actual number.

If the reserve fails, the run goes ON HOLD with reason `insufficient_credits`,
a summary, and no certificate. The lead goes to `on_hold` too. Nothing was
charged and no layer ran, so there is no partial verdict to trust or distrust.
The run can be retried after a top-up by enqueuing `VerificationJob` again.

A canceled account is put on hold before the reserve, with reason
`account_canceled`. A past-due account can still run while it has credits, and
the dashboard flags it.

### The ledger

`CreditTransaction` records every balance change with `balance_after`:
`charge` (negative), `refund` (positive), `grant`, and `adjustment` (from a
super-admin edit). DB checks reject a zero amount and a negative balance. The
account's `credits_remaining` is the running balance; the ledger is the audit
trail.

### Out of credits and the dashboard

The super-admin account list shows total credits across accounts, the past-due
count, the at-risk count, and open hold counts per account. Each account page
shows its users, pixels, recent verifications, and recent ledger rows. An
account is at risk when it is past due or when `credits_remaining` is at or
below one day of burn. Runway is `credits_remaining / avg_daily_burn`.

AutoInsure is the seeded problem account: about 48 credits left after the
seeded runs, 410 per day burn, past due. That is under a day of runway, and the
dashboard flags it.

Account users also get a Credits page at `/credits` with the same balance,
burn, runway and ledger, scoped to their account.

---

## 6. Real-time transport

Choice: Server-Sent Events over `ActionController::Live`.

Flow:

1. The pixel boots a session and posts `/pixel/visit`.
2. On submit it posts `/pixel/leads`. The response returns the lead id.
3. The pixel opens `GET /pixel/leads/:id/activity` with `EventSource`.
4. The server writes `layer_result`, `final_verdict`, and generic `activity`
   events as each `Activity` row appears.

Why SSE:

- Traffic is one way, server to browser. SSE is a plain HTTP response with a
  text format, so it works through proxies and needs no protocol upgrade.
- `EventSource` reconnects on its own and resends `Last-Event-ID`. The stream
  replays every activity with `id > last_event_id`, so a dropped connection
  loses nothing. That is the reason the events are persisted in `Activity`
  first: the stream is a reader over a durable log, not the source of truth.
- No extra dependency. No ActionCable channel, no Redis pub/sub, no JS client
  library beyond the browser API.
- The same `Activity` rows power the CRM timeline, so the live panel and the
  historical record can never disagree.

Implementation details: the stream sends a keep-alive comment every 0.5 seconds
while it polls for new rows, stops when the latest verification is finished, and
caps at 60 seconds. The cap keeps a forgotten tab from holding a thread forever.
The client reconnects if the run is still going.

What I traded away:

- A held Rails thread per open stream. That is fine for a demo and a few
  concurrent buyers, not for thousands.
- Up to 0.5 seconds of latency, which nobody notices next to mock provider
  calls.
- No bidirectional channel. If the page ever needs to send events back, this
  design would need a second endpoint.
- At scale I would move to ActionCable or AnyCable backed by Redis, or a
  dedicated SSE fan-out, so one worker does not own one connection.

---

## 7. Duplicate detection

Duplicate detection reads two sources, both scoped to the lead's account:

1. The buyer's CRM (`CrmRecord`), matched on phone or email.
2. Leads received in the previous 30 days, matched on phone or email and
   windowed by `submitted_at` (not `created_at`), because `submitted_at` is when
   the buyer would have received it.

Outcomes:

- Exact match (same phone and email): `failed`. Duplicate is a hard stop, so
  REJECT.
- Soft match (phone or email only): `warning`. The score stays high, the
  warning stays visible, and by default it does not block ACCEPT.
- No match: `passed`.

When a run ends ACCEPT, the lead is written into the buyer CRM as a
`CrmRecord`. The next submission of the same person is then an exact duplicate.

Tenant scoping is what keeps this honest: a Medicare Edge lead is never
compared against a SolarPro CRM record, because the queries run inside the
current tenant.

---

## 8. Consent certificates

Each completed run issues one `ConsentCertificate`:

- `serial_number`: `CERT-<uuid>`.
- `digest`: SHA256 of the canonicalized payload.
- `payload` (jsonb): version, issued time, account block (public id, company),
  lead block (public id, name, email, phone, landing page, TrustedForm URL,
  consent flag and time, capture time), verification block (verdict, score,
  reason codes, summary, completed time, policy snapshot), and a layers array
  with each layer's name, state, outcome, weight, points, and detail.
- `issued_at`, `status` (`issued` or `revoked`).

Tamper evidence: the digest is computed over `JSON.generate` of the payload with
hash keys sorted recursively. Recomputing the digest from the stored payload and
comparing it to the stored digest detects any edit. The digest is unique in the
database.

Immutability: `before_update` raises `ActiveRecord::ReadOnlyRecord`. There is no
update path in the app.

Public verification: `GET /verify/:digest` (64 hex characters) is unauthenticated
and serves HTML and JSON. It reports whether the digest still matches, plus the
serial, issue time, status, and verdict. It does not expose the lead's PII.

---

## 9. Pixel security

- Cross-account writes: the pixel id is looked up globally, then everything is
  created through that pixel. A lead cannot be posted into a different
  account's tables.
- Origin control: each pixel has an allowed domain list, checked against the
  `Origin` or `Referer` host. CORS is opened only for `/pixel/*`.
- Client side is public by design: the pixel id, endpoint, and form capture.
  Server side holds every verdict, weight, and credit decision. The pixel can
  submit data, it cannot read account data.
- The public endpoints are rate limited, origin checked, and reject inactive
  pixels. The pixel id is still a bearer credential, and a non-browser client
  can spoof `Origin` or replay a session id. Signed session tokens and replay
  protection are the next hardening step. The activity stream uses the public
  lead token, not the integer id.

---

## 10. Stubbed, gaps, and another week

### Stubbed

- All vendor calls read local fixtures (`MockData`) instead of real APIs. The
  layer classes have real evaluation logic over the fixture shapes, so swapping
  in an HTTP client means changing the payload source, not the engine.
- No real TrustedForm API. The TrustedForm URL is captured on the lead and the
  status comes from the fixture.
- No real billing or Stripe. Credits are counters and a ledger in Postgres.
- No real email delivery. Devise is configured, and seed users are confirmed.
- Voice AI is fixture only. There is no audio analysis.
- No payment or subscription sync. Plans and status are columns on `Account`.

### Known gaps

- `db:seed` verifies every unverified lead at the end. Once the ledger has
  entries, re-seeding keeps the current credit balances.
- No policy editor UI. Policies are changed in the console or database.
- Certificate immutability is app level only. There is no DB trigger, and
  `dependent: :destroy` could still delete certificates with their account.
- A retried run can issue a second certificate for the same lead, because there
  is no unique index on `consent_certificate.lead_id`.
- `VerificationJob` takes a per-lead lock and skips a duplicate run if one is
  still active within 10 minutes. Sidekiq retries remain, and a hard crash can
  still leave a stale `running` verification after that window.
- On-hold runs are not resumed automatically after a top-up. They need
  `VerificationJob` enqueued again.
- The SSE stream holds a thread per viewer and stops after 60 seconds.
- Field focus and blur events are shown in the browser panel but not persisted
  server side. Only session, lead, verification, and certificate events become
  `Activity` rows.
- No login lockout or brute-force throttle. Pixel endpoints do have rate
  limits. Authenticated CRM URLs still use integer ids.

### Another week

1. Timeouts and circuit breakers around real vendor calls, so a slow provider
   cannot hold a worker forever.
2. A policy editor (weights, hard stops, thresholds, fail modes) with a preview
   of the effect on recent leads.
3. Real vendor adapters behind the existing layer interface, with per-call
   timeouts and circuit breakers.
4. DB-level guarantees: a unique certificate per lead, and a trigger that blocks
   certificate updates and deletes.
5. A Redis-backed real-time fan-out (ActionCable or AnyCable) to replace the
   thread-per-stream model.
6. Signed pixel session tokens and replay protection on top of the existing
   rate limits.
7. Certificate export (PDF) and a buyer-facing verification portal.
8. More tests around SSE replay and concurrent credit settlement.

The biggest risk in the current design is the real-time layer: one Rails thread
per open stream does not scale, and it is the piece most likely to fall over
under real traffic. The second is that certificate immutability is only as
strong as the application layer.

---

## 11. Answers to the design questions

### 1. Core models, and where a verification run lives

`Account` is the tenant. `User` belongs to it. `Pixel` belongs to it and owns
`Visit` and `Lead`. A `Verification` is the run: it belongs to one lead, holds
the policy snapshot, decision, score, reason codes, and credit charge, and owns
`LayerResult` rows. `ConsentCertificate` is the output tied to one
verification. `Activity` is the timeline, `CreditTransaction` is the ledger,
`CrmRecord` is duplicate input, and `ConsensusPolicy` is the rulebook. See the
diagram in section 2.

### 2. not-enabled, not-applicable, and returned-a-verdict

`LayerResult.state` is an enum with five values: `not_enabled`,
`not_applicable`, `succeeded`, `errored`, `unavailable`. `outcome` is separate:
`passed`, `warning`, `failed`, `skipped`, `unknown`. Did-not-run rows are
`skipped`, the engine excludes them, and the certificate prints the state next
to every layer. A layer that ran and failed is `succeeded` + `failed`, which is
very different from `errored`.

### 3. Hard stops vs weighted signals

Hard stops: confirmed litigator, DNC blocked, TrustedForm mismatch or expired,
exact duplicate, confirmed bot or fraud farm, voice-actor or synthetic voice.
They are gates where the lead is unsafe or unprovable. Weighted: VPN, phone
disagreement, email disagreement, enrichment disagreement, suspect Anura,
suspect Blacklist. They reduce confidence but need a human. The full list and
weights are in section 3.

### 4. N results into ACCEPT / REVIEW / REJECT + a reason

Normalized score: passed earns full weight, warning earns half, failed earns
zero. `score = points / weight * 100`. Hard stop forces score 0 and REJECT.
Otherwise ACCEPT at 80 or more with no blocking signal, REVIEW at 40 or more,
REJECT below 40. Reason codes are accumulated per layer and stored with the
verification, and the summary names the deciding factor.

### 5. Unavailable or errored layer: open or closed?

Per policy, per layer. Defaults: TrustedForm, DNC, Blacklist, Phone, Email, and
Duplicate fail closed (the weight stays, points are zero, ACCEPT is blocked).
Enrichment and Voice fail open (weight becomes zero, the absence is recorded in
reason codes). The rationale: consent and legal gates should not pass because a
vendor was down; value-add layers should not punish a lead. Both choices are
visible in the certificate.

### 6. How a buyer tunes the engine

`ConsensusPolicy.config` is jsonb, deep-merged over defaults. A buyer can change
weights, thresholds, the hard-stop list, and fail modes without code changes.
The merged config is snapshotted onto each run. No UI yet.

### 7. Guaranteeing one account never sees another's data at the query layer

`acts_as_tenant` with `require_tenant = true` adds a default account scope to
every tenant model and raises if no tenant is set. Controllers set the tenant
from the current user. Pundit scopes and policies enforce role and ownership,
and record lookups go through `policy_scope(...).find`. The tenant isolation
spec proves that a query under account A returns only A's leads, and that a
query with no tenant raises.

### 8. How super_admin is different, without leaking power

A super admin has no account and a role of 0. The DB check enforces that every
non-super-admin has an account, though it does not forbid a super admin from
having one. Their
policy scopes resolve unscoped, but only pages that explicitly ask for
cross-account data wrap reads in `ActsAsTenant.without_tenant`. Normal pages
still load a record, authorize it, and then set the tenant to that record's
account. Account admins and members never get `without_tenant`. Sidekiq Web is
super-admin only.

### 9. When exactly a credit is consumed

Per run, priced by the layers that actually ran, minimum 1. Estimated up front
under an account row lock, refunded down to the actual cost after. This follows
vendor cost, prevents overspending under concurrency, and keeps unused layers
free. Not per lead (reruns cost again), not a flat fee (a thin stack should be
cheaper).

### 10. Zero credits mid-verification

The reserve happens before any layer runs. If it fails, the verification goes
ON HOLD with `insufficient_credits`, the lead goes on hold, nothing is charged,
and no certificate is issued. The dashboard shows hold counts per account,
balances, burn rate, runway days, and a past-due flag. AutoInsure is flagged at
80 credits with 410 per day burn. Warning starts when remaining credits are at
or below one day of burn.

### 11. What goes in a certificate, and tamper evidence

Account identity, lead identity and consent fields, TrustedForm reference,
verdict, score, reason codes, summary, policy snapshot, and every layer's state,
outcome, weight, points, and detail, plus an issued timestamp. Tamper evidence
is a SHA256 digest over the canonical (sorted key) JSON payload, stored
alongside it and checked at `/verify/:digest`. Updates raise at the model layer.

### 12. Sync or background jobs for the layer calls

Background. `Leads::Ingest` creates the lead and enqueues `VerificationJob`
(Sidekiq). The pixel must return quickly, each run makes many provider calls,
and the UI can stream progress from the activity log. The job runs the layers
sequentially in one process for now. Per-layer jobs would parallelize better but
complicate the credit settlement and consensus ordering, so they are a next
step, not a first step.

### 13. Which real-time transport, and what I traded away

SSE via `ActionController::Live`, with `Last-Event-ID` replay over the persisted
`Activity` rows. I traded away bidirectional messaging, thread efficiency, and
sub-second latency. In return I got a simple protocol, automatic reconnection,
durable replay, and no extra infrastructure. See section 6.

### 14. First thing next, and the biggest risk

First: vendor timeouts and circuit breakers, then signed pixel session tokens.
Biggest risk: the SSE design (one thread per open stream) does not scale, and
certificate immutability is enforced only in application code. Both are named
in section 10.
