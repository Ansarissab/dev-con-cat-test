# Super Pixel: Take-Home Assignment

This repo is a take-home assignment for a full-stack Ruby on Rails engineer. It
has the brief, the mock data, and a working Rails app. The app is the solution,
and `SOLUTION.md` explains the design and the trade-offs.

> Inspired by the "catching consent" super-pixel concept: one pixel that runs a
> lead through many fraud/consent detection layers at once and issues a verdict
> plus a consent certificate.

## Start here
1. Read **[`ASSIGNMENT.md`](ASSIGNMENT.md)**, the full brief and deliverables.
2. Read **[`docs/DESIGN_QUESTIONS.md`](docs/DESIGN_QUESTIONS.md)**, the
   judgement calls we care about, before you write code.
3. Skim **[`docs/provider-modules.md`](docs/provider-modules.md)** and
   **[`docs/data-contracts.md`](docs/data-contracts.md)** to understand the data.
4. Open **[`docs/pixel-spec.md`](docs/pixel-spec.md)** for the pixel + real-time
   requirements.
5. Grading is transparent, see **[`EVALUATION.md`](EVALUATION.md)**.

## Try the demo

Run the app first (see below), then open <http://localhost:3000>. Fill in the
form and submit. The pixel sends the lead to the Rails app, and the panel on the
right shows the real layer results as they finish. It rotates through the mock
profiles, so each submission shows a different case. Guests land on this page.
Sign in to use the CRM, pixels, credits and the super-admin pages.

```
examples/
├── super-pixel.js     # the embeddable snippet (like a TrustedForm tag)
└── landing-page.html  # a funnel page with a real-time activity panel
```

## What's in this repo
```
ASSIGNMENT.md          # the brief (read first)
EVALUATION.md          # how we grade (open on purpose)
README.md              # this file
SOLUTION.md            # design notes and trade-offs
app/                   # the Rails application
db/                    # migrations, schema, seeds
spec/                  # RSpec suite
docs/                  # provider specs, data contracts, pixel spec, design Qs
mock-data/             # leads, accounts, users, CRM, and provider fixtures
examples/              # original pixel snippet + landing page
```

## Timebox
**3 to 5 business days.** Please don't exceed it. Depth over breadth, a crisp core
with a clear `SOLUTION.md` beats a sprawling half-built system.

## What we're really looking for
How **you** think. Use AI tools if you like, but the follow-up interview digs
into your architecture, and the parts that matter, the data model, the
consensus engine, multi-tenant isolation, credit accounting, and a genuinely
real-time pixel, are the parts you have to drive yourself. Show us your
reasoning.

## Submitting
Push to a Git repo (this zip is structured to become one, see below) and share
the link, or send a zip of your finished app. Include your `SOLUTION.md`.

### Turning this into a GitHub repo
```bash
cd catching-consent-assignment
git init
git add .
git commit -m "Assignment starter kit"
git branch -M main
git remote add origin git@github.com:YOUR-ORG/super-pixel-assignment.git
git push -u origin main
```

## Run it

You need Ruby 4.0.10, Postgres and Redis.

```bash
bundle install
bin/rails db:prepare
bin/rails db:seed
bin/dev
```

Open <http://localhost:3000>. The seed loads the mock data and runs a
verification for every lead, so the CRM has real verdicts right away. Redis is
needed for Sidekiq.

Sign in at <http://localhost:3000/users/sign_in>. All seed users have the
password `Password123!`.

- `admin@catchingconsent.example` (super admin)
- `dana@solarpro.example` (account admin)
- `priya@medicareedge.example` (account admin)
- `chris@autoinsure.example` (account admin)
- `luis@solarpro.example` (member)
- `tom@medicareedge.example` (member)

Run the checks with:

```bash
bundle exec rspec
bin/rubocop
bin/brakeman
bin/bundler-audit
```
