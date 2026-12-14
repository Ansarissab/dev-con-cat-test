# frozen_string_literal: true

if defined?(Bullet)
  Bullet.enable = true
  Bullet.rails_logger = true
  Bullet.unused_eager_loading_enable = false
  Bullet.counter_cache_enable = false
  Bullet.raise = Rails.env.test?
end
