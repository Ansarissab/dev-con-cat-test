# frozen_string_literal: true

Rails.application.config.middleware.insert_before 0, Rack::Cors do
  allow do
    origins "*"

    resource "/pixel/*",
             headers: :any,
             methods: %i[get post options],
             credentials: false
  end
end
