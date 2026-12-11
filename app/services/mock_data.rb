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
  end
end
