# frozen_string_literal: true

class MockDataSeeder
  LAYER_NAMES = {
    "anura" => "Anura",
    "trustedform" => "TrustedForm",
    "dnc" => "DNC.com",
    "blacklist_alliance" => "Blacklist Alliance",
    "phone_validation" => "Phone Validation",
    "email_validation" => "Email Validation",
    "vpn_proxy" => "VPN & Proxy Detection",
    "enrichment" => "Data Enrichment",
    "duplicate_detection" => "Duplicate Detection",
    "voice" => "Voice AI"
  }.freeze

  PIXELS = {
    "px_9f2a01" => { account: "acct_solarpro", name: "Solar Savings Quote",
                     domains: [ "solar-savings.example.com" ] },
    "px_3b7c22" => { account: "acct_medicareedge", name: "Medicare Enroll",
                     domains: [ "medicare-help.example.com" ] },
    "px_7d51f0" => { account: "acct_autoinsure", name: "Auto Quotes",
                     domains: [ "auto-quotes.example.com" ] }
  }.freeze

  DEV_PASSWORD = "Password123!"

  def self.call
    new.call
  end

  def initialize
    mock_path = Rails.root.join("mock-data")
    @accounts_data = JSON.parse(File.read(mock_path.join("accounts.json")))
    @users_data = JSON.parse(File.read(mock_path.join("users.json")))
    @leads_data = JSON.parse(File.read(mock_path.join("leads.json")))
    @crm_data = JSON.parse(File.read(mock_path.join("buyers_crm.json")))
  end

  def call
    ActiveRecord::Base.transaction do
      seed_layers
      seed_accounts
      seed_users
      seed_pixels
      seed_crm_records
      seed_leads
    end

    summary
  end

  private

  def seed_layers
    @layers = @accounts_data.fetch("module_costs_in_credits").map do |key, cost|
      Layer.find_or_initialize_by(key: key).tap do |layer|
        layer.name = LAYER_NAMES.fetch(key, key.humanize)
        layer.credit_cost = cost
        layer.active = true
        layer.save!
      end
    end.index_by(&:key)
  end

  def seed_accounts
    @accounts = @accounts_data.fetch("accounts").map do |attrs|
      account = Account.find_or_initialize_by(external_id: attrs.fetch("account_id"))
      account.assign_attributes(
        public_id: attrs.fetch("account_id"),
        company_name: attrs.fetch("company_name"),
        plan: attrs.fetch("plan"),
        status: attrs.fetch("status"),
        cycle_start: attrs.fetch("cycle_start"),
        cycle_end: attrs.fetch("cycle_end"),
        billing_contact: attrs["billing_contact"]
      )

      unless account.persisted? &&
             CreditTransaction.unscoped.where(account_id: account.id).exists?
        account.assign_attributes(
          monthly_credit_allowance: attrs.fetch("monthly_credit_allowance"),
          credits_used_this_cycle: attrs.fetch("credits_used_this_cycle"),
          credits_remaining: attrs.fetch("credits_remaining"),
          avg_daily_burn: attrs.fetch("avg_daily_burn")
        )
      end

      account.save!

      ActsAsTenant.with_tenant(account) do
        @layers.each_value do |layer|
          account_layer = AccountLayer.find_or_initialize_by(account: account, layer: layer)
          account_layer.enabled = attrs.fetch("enabled_modules").include?(layer.key)
          account_layer.save!
        end

        ConsensusPolicy.find_or_initialize_by(account: account, name: "Default").tap do |policy|
          policy.active = true
          policy.save!
        end
      end

      account
    end.index_by(&:external_id)
  end

  def seed_users
    @users_data.fetch("users").each do |attrs|
      user = User.find_or_initialize_by(email: attrs.fetch("email"))
      user.assign_attributes(
        public_id: attrs.fetch("user_id"),
        name: attrs.fetch("name"),
        role: attrs.fetch("role"),
        account: attrs["account_id"] ? @accounts.fetch(attrs["account_id"]) : nil,
        password: DEV_PASSWORD,
        password_confirmation: DEV_PASSWORD,
        confirmed_at: Time.current
      )
      user.save!
    end
  end

  def seed_pixels
    PIXELS.each do |public_id, attrs|
      account = @accounts.fetch(attrs.fetch(:account))

      ActsAsTenant.with_tenant(account) do
        pixel = Pixel.find_or_initialize_by(public_id: public_id)
        pixel.assign_attributes(
          account: account,
          name: attrs.fetch(:name),
          allowed_domains: attrs.fetch(:domains),
          active: true
        )
        pixel.save!
      end
    end
  end

  def seed_crm_records
    @crm_data.fetch("crm_records").each do |account_external_id, records|
      account = @accounts.fetch(account_external_id)

      ActsAsTenant.with_tenant(account) do
        records.each do |attrs|
          record = CrmRecord.find_or_initialize_by(account: account,
                                                   external_id: attrs.fetch("crm_id"))
          record.assign_attributes(
            public_id: attrs.fetch("crm_id"),
            first_name: attrs["first_name"],
            last_name: attrs["last_name"],
            email: attrs["email"],
            phone: attrs["phone"],
            recorded_at: attrs["created_at"]
          )
          record.save!
        end
      end
    end
  end

  def seed_leads
    @leads_data.fetch("leads").each do |attrs|
      account = @accounts.fetch(attrs.fetch("account_id"))

      ActsAsTenant.with_tenant(account) do
        pixel = Pixel.find_by!(public_id: attrs.fetch("pixel_id"))
        lead = Lead.find_or_initialize_by(external_id: attrs.fetch("lead_id"))
        captured_at = Time.zone.parse(attrs.fetch("captured_at"))
        lead.assign_attributes(
          public_id: attrs.fetch("lead_id"),
          account: account,
          pixel: pixel,
          first_name: attrs.fetch("first_name"),
          last_name: attrs.fetch("last_name"),
          email: attrs.fetch("email"),
          phone: attrs.fetch("phone"),
          ip_address: attrs["ip_address"],
          user_agent: attrs["user_agent"],
          landing_page_url: attrs.fetch("landing_page_url"),
          campaign: attrs["campaign"],
          trusted_form_cert_url: attrs["trusted_form_cert_url"],
          form_dwell_ms: attrs.fetch("form_dwell_ms"),
          captured_at: captured_at,
          submitted_at: captured_at + (attrs.fetch("form_dwell_ms") / 1000.0),
          status: :received
        )
        lead.save!
      end
    end
  end

  def summary
    ActsAsTenant.without_tenant do
      {
        accounts: Account.count,
        users: User.count,
        layers: Layer.count,
        pixels: Pixel.count,
        crm_records: CrmRecord.count,
        leads: Lead.count
      }
    end
  end
end
