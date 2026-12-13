# frozen_string_literal: true

module MockData
  ROOT = Rails.root.join("mock-data")

  class << self
    def json(file)
      JSON.parse(File.read(ROOT.join(file)))
    end

    def provider(key)
      @providers ||= {}
      @providers[key] ||= json("providers/#{key}.json").fetch("results")
    end

    def leads
      @leads ||= json("leads.json").fetch("leads")
    end

    def lead_profile(lead_id)
      leads.find { |row| row["lead_id"] == lead_id }
    end

    def lead_key(lead)
      return lead.external_id if lead.external_id.present?

      match = leads.find do |row|
        row["email"].casecmp?(lead.email) || row["phone"] == lead.phone
      end

      match&.fetch("lead_id")
    end
  end
end
