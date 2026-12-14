source "https://rubygems.org"

# Bundle edge Rails instead: gem "rails", github: "rails/rails", branch: "main"
gem "rails", "~> 8.1.3"
# The modern asset pipeline for Rails
gem "propshaft"
# Use postgresql as the database for Active Record
gem "pg", "~> 1.1"
# Use the Puma web server
gem "puma", ">= 5.0"
# Use JavaScript with ESM import maps
gem "importmap-rails"
# Hotwire's SPA-like page accelerator
gem "turbo-rails"
# Hotwire's modest JavaScript framework
gem "stimulus-rails"
# Use Tailwind CSS
gem "tailwindcss-rails"
# Build JSON APIs with ease
gem "jbuilder"

# Background processing
gem "sidekiq"
gem "redis"

# Pagination
gem "pagy"

# Authentication and authorization
gem "devise"
gem "pundit"

# Row-level multi-tenancy
gem "acts_as_tenant"

# Slim view templates
gem "slim-rails"

# Cross-origin requests from the embeddable pixel
gem "rack-cors"

# Use Active Model has_secure_password
# gem "bcrypt", "~> 3.1.7"

# Windows does not include zoneinfo files, so bundle the tzinfo-data gem
gem "tzinfo-data", platforms: %i[ windows jruby ]

# Reduces boot times through caching; required in config/boot.rb
gem "bootsnap", require: false

group :development, :test do
  gem "debug", platforms: %i[ mri windows ], require: "debug/prelude"
  gem "bullet"

  # Audits gems for known security defects (use config/bundler-audit.yml to ignore issues)
  gem "bundler-audit", require: false

  # Static analysis for security vulnerabilities
  gem "brakeman", require: false

  # Omakase Ruby styling
  gem "rubocop-rails-omakase", require: false
  gem "rubocop-rspec", require: false

  # Testing
  gem "rspec-rails"
  gem "factory_bot_rails"
end

group :development do
  # Use console on exceptions pages
  gem "web-console"
end
