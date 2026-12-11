# frozen_string_literal: true

summary = MockDataSeeder.call

puts "Seeded #{summary[:accounts]} accounts, #{summary[:users]} users, " \
     "#{summary[:layers]} layers, #{summary[:pixels]} pixels, " \
     "#{summary[:crm_records]} CRM records and #{summary[:leads]} leads."
