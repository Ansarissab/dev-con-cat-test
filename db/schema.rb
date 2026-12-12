# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_12_11_081700) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "account_layers", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "layer_id", null: false
    t.boolean "enabled", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id", "layer_id"], name: "index_account_layers_on_account_id_and_layer_id", unique: true
    t.index ["account_id"], name: "index_account_layers_on_account_id"
    t.index ["layer_id"], name: "index_account_layers_on_layer_id"
  end

  create_table "accounts", force: :cascade do |t|
    t.string "company_name", null: false
    t.string "external_id", null: false
    t.integer "plan", default: 0, null: false
    t.integer "status", default: 0, null: false
    t.integer "monthly_credit_allowance", default: 0, null: false
    t.integer "credits_used_this_cycle", default: 0, null: false
    t.integer "credits_remaining", default: 0, null: false
    t.integer "avg_daily_burn", default: 0, null: false
    t.date "cycle_start"
    t.date "cycle_end"
    t.string "billing_contact"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "public_id", null: false
    t.index ["external_id"], name: "index_accounts_on_external_id", unique: true
    t.index ["public_id"], name: "index_accounts_on_public_id", unique: true
    t.check_constraint "monthly_credit_allowance >= 0 AND credits_used_this_cycle >= 0 AND credits_remaining >= 0 AND avg_daily_burn >= 0", name: "accounts_credits_check"
    t.check_constraint "plan = ANY (ARRAY[0, 1, 2])", name: "accounts_plan_check"
    t.check_constraint "status = ANY (ARRAY[0, 1, 2])", name: "accounts_status_check"
  end

  create_table "activities", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "lead_id"
    t.bigint "verification_id"
    t.string "kind", null: false
    t.string "message"
    t.jsonb "payload", default: {}, null: false
    t.datetime "occurred_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "initiator", default: "system", null: false
    t.string "result", default: "info", null: false
    t.index ["account_id", "occurred_at"], name: "index_activities_on_account_id_and_occurred_at"
    t.index ["account_id"], name: "index_activities_on_account_id"
    t.index ["lead_id", "occurred_at"], name: "index_activities_on_lead_id_and_occurred_at"
    t.index ["lead_id"], name: "index_activities_on_lead_id"
    t.index ["verification_id"], name: "index_activities_on_verification_id"
  end

  create_table "consensus_policies", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.string "name", null: false
    t.jsonb "config", default: {}, null: false
    t.boolean "active", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id", "name"], name: "index_consensus_policies_on_account_id_and_name", unique: true
    t.index ["account_id"], name: "index_consensus_policies_on_account_id"
  end

  create_table "consent_certificates", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "lead_id", null: false
    t.bigint "verification_id", null: false
    t.string "serial_number", null: false
    t.string "digest", null: false
    t.jsonb "payload", default: {}, null: false
    t.datetime "issued_at", null: false
    t.integer "status", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_consent_certificates_on_account_id"
    t.index ["digest"], name: "index_consent_certificates_on_digest", unique: true
    t.index ["lead_id"], name: "index_consent_certificates_on_lead_id"
    t.index ["serial_number"], name: "index_consent_certificates_on_serial_number", unique: true
    t.index ["verification_id"], name: "index_consent_certificates_on_verification_id"
    t.check_constraint "status = ANY (ARRAY[0, 1])", name: "consent_certificates_status_check"
  end

  create_table "credit_transactions", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "lead_id"
    t.bigint "verification_id"
    t.integer "kind", default: 0, null: false
    t.integer "amount", null: false
    t.integer "balance_after", null: false
    t.string "description"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_credit_transactions_on_account_id"
    t.index ["lead_id"], name: "index_credit_transactions_on_lead_id"
    t.index ["verification_id", "kind"], name: "index_credit_transactions_on_verification_id_and_kind", unique: true, where: "(verification_id IS NOT NULL)"
    t.index ["verification_id"], name: "index_credit_transactions_on_verification_id"
    t.check_constraint "amount <> 0", name: "credit_transactions_amount_check"
    t.check_constraint "balance_after >= 0", name: "credit_transactions_balance_check"
    t.check_constraint "kind = ANY (ARRAY[0, 1, 2, 3])", name: "credit_transactions_kind_check"
  end

  create_table "crm_records", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.string "external_id", null: false
    t.string "first_name"
    t.string "last_name"
    t.string "email"
    t.string "phone"
    t.datetime "recorded_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "public_id", null: false
    t.index ["account_id", "email"], name: "index_crm_records_on_account_id_and_email"
    t.index ["account_id", "external_id"], name: "index_crm_records_on_account_id_and_external_id", unique: true
    t.index ["account_id", "phone"], name: "index_crm_records_on_account_id_and_phone"
    t.index ["account_id"], name: "index_crm_records_on_account_id"
    t.index ["public_id"], name: "index_crm_records_on_public_id", unique: true
  end

  create_table "layer_results", force: :cascade do |t|
    t.bigint "verification_id", null: false
    t.bigint "layer_id"
    t.string "layer_key", null: false
    t.integer "state", default: 0, null: false
    t.integer "outcome", default: 0, null: false
    t.decimal "weight", precision: 5, scale: 2, default: "0.0", null: false
    t.decimal "points", precision: 6, scale: 2, default: "0.0", null: false
    t.text "detail"
    t.jsonb "raw_payload", default: {}, null: false
    t.integer "duration_ms"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["layer_id"], name: "index_layer_results_on_layer_id"
    t.index ["verification_id", "layer_key"], name: "index_layer_results_on_verification_id_and_layer_key", unique: true
    t.index ["verification_id"], name: "index_layer_results_on_verification_id"
    t.check_constraint "outcome = ANY (ARRAY[0, 1, 2, 3, 4])", name: "layer_results_outcome_check"
    t.check_constraint "state = ANY (ARRAY[0, 1, 2, 3, 4])", name: "layer_results_state_check"
  end

  create_table "layers", force: :cascade do |t|
    t.string "key", null: false
    t.string "name", null: false
    t.integer "credit_cost", default: 1, null: false
    t.boolean "active", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["key"], name: "index_layers_on_key", unique: true
    t.check_constraint "credit_cost >= 0", name: "layers_credit_cost_check"
  end

  create_table "leads", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "pixel_id", null: false
    t.bigint "visit_id"
    t.string "external_id"
    t.string "first_name", null: false
    t.string "last_name", null: false
    t.string "email", null: false
    t.string "phone", null: false
    t.inet "ip_address"
    t.string "user_agent"
    t.string "landing_page_url", null: false
    t.string "campaign"
    t.string "trusted_form_cert_url"
    t.integer "form_dwell_ms", default: 0, null: false
    t.datetime "captured_at", null: false
    t.datetime "submitted_at", null: false
    t.integer "status", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "public_id", null: false
    t.boolean "consent_given", default: false, null: false
    t.datetime "consent_at"
    t.index ["account_id", "email"], name: "index_leads_on_account_id_and_email"
    t.index ["account_id", "phone"], name: "index_leads_on_account_id_and_phone"
    t.index ["account_id"], name: "index_leads_on_account_id"
    t.index ["external_id"], name: "index_leads_on_external_id", unique: true
    t.index ["pixel_id"], name: "index_leads_on_pixel_id"
    t.index ["public_id"], name: "index_leads_on_public_id", unique: true
    t.index ["visit_id"], name: "index_leads_on_visit_id"
    t.check_constraint "form_dwell_ms >= 0", name: "leads_form_dwell_check"
    t.check_constraint "status = ANY (ARRAY[0, 1, 2, 3, 4])", name: "leads_status_check"
  end

  create_table "pixel_layers", force: :cascade do |t|
    t.bigint "pixel_id", null: false
    t.bigint "layer_id", null: false
    t.boolean "enabled", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["layer_id"], name: "index_pixel_layers_on_layer_id"
    t.index ["pixel_id", "layer_id"], name: "index_pixel_layers_on_pixel_id_and_layer_id", unique: true
    t.index ["pixel_id"], name: "index_pixel_layers_on_pixel_id"
  end

  create_table "pixels", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.string "public_id", null: false
    t.string "name", null: false
    t.string "allowed_domains", default: [], null: false, array: true
    t.boolean "active", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_pixels_on_account_id"
    t.index ["public_id"], name: "index_pixels_on_public_id", unique: true
  end

  create_table "users", force: :cascade do |t|
    t.string "email", default: "", null: false
    t.string "encrypted_password", default: "", null: false
    t.string "reset_password_token"
    t.datetime "reset_password_sent_at"
    t.datetime "remember_created_at"
    t.string "confirmation_token"
    t.datetime "confirmed_at"
    t.datetime "confirmation_sent_at"
    t.string "unconfirmed_email"
    t.string "name", null: false
    t.integer "role", default: 2, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "account_id"
    t.string "public_id", null: false
    t.index ["account_id"], name: "index_users_on_account_id"
    t.index ["confirmation_token"], name: "index_users_on_confirmation_token", unique: true
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["public_id"], name: "index_users_on_public_id", unique: true
    t.index ["reset_password_token"], name: "index_users_on_reset_password_token", unique: true
    t.check_constraint "account_id IS NOT NULL OR role = 0", name: "users_account_for_non_super_admin_check"
    t.check_constraint "role = ANY (ARRAY[0, 1, 2])", name: "users_role_check"
  end

  create_table "verifications", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "lead_id", null: false
    t.bigint "consensus_policy_id"
    t.integer "status", default: 0, null: false
    t.integer "verdict", default: 0, null: false
    t.decimal "score", precision: 5, scale: 2, default: "0.0", null: false
    t.jsonb "reason_codes", default: [], null: false
    t.text "summary"
    t.jsonb "policy_snapshot", default: {}, null: false
    t.integer "credits_charged", default: 0, null: false
    t.datetime "started_at"
    t.datetime "completed_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_verifications_on_account_id"
    t.index ["consensus_policy_id"], name: "index_verifications_on_consensus_policy_id"
    t.index ["lead_id", "created_at"], name: "index_verifications_on_lead_id_and_created_at"
    t.index ["lead_id"], name: "index_verifications_on_lead_id"
    t.check_constraint "credits_charged >= 0", name: "verifications_credits_check"
    t.check_constraint "score >= 0::numeric AND score <= 100::numeric", name: "verifications_score_check"
    t.check_constraint "status = ANY (ARRAY[0, 1, 2, 3, 4])", name: "verifications_status_check"
    t.check_constraint "verdict = ANY (ARRAY[0, 1, 2, 3])", name: "verifications_verdict_check"
  end

  create_table "visits", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "pixel_id", null: false
    t.string "session_id", null: false
    t.string "page_url"
    t.string "referrer"
    t.string "user_agent"
    t.inet "ip_address"
    t.datetime "started_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_visits_on_account_id"
    t.index ["pixel_id"], name: "index_visits_on_pixel_id"
    t.index ["session_id"], name: "index_visits_on_session_id", unique: true
  end

  add_foreign_key "account_layers", "accounts"
  add_foreign_key "account_layers", "layers"
  add_foreign_key "activities", "accounts"
  add_foreign_key "activities", "leads"
  add_foreign_key "activities", "verifications"
  add_foreign_key "consensus_policies", "accounts"
  add_foreign_key "consent_certificates", "accounts"
  add_foreign_key "consent_certificates", "leads"
  add_foreign_key "consent_certificates", "verifications"
  add_foreign_key "credit_transactions", "accounts"
  add_foreign_key "credit_transactions", "leads"
  add_foreign_key "credit_transactions", "verifications"
  add_foreign_key "crm_records", "accounts"
  add_foreign_key "layer_results", "layers"
  add_foreign_key "layer_results", "verifications"
  add_foreign_key "leads", "accounts"
  add_foreign_key "leads", "pixels"
  add_foreign_key "leads", "visits"
  add_foreign_key "pixel_layers", "layers"
  add_foreign_key "pixel_layers", "pixels"
  add_foreign_key "pixels", "accounts"
  add_foreign_key "users", "accounts"
  add_foreign_key "verifications", "accounts"
  add_foreign_key "verifications", "consensus_policies"
  add_foreign_key "verifications", "leads"
  add_foreign_key "visits", "accounts"
  add_foreign_key "visits", "pixels"
end
