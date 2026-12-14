source "https://rubygems.org"

gem "mcp", "~> 1.6"

if ENV["ROLL_CALL_PATH"]
  gem "roll_call", path: ENV.fetch("ROLL_CALL_PATH")
else
  gem "roll_call", git: "https://github.com/MICharisma/roll_call.git", ref: "dfb2b4b96549034c58fbf4d60d88072711987325"
end

gem "in_ear_monitor", git: "https://github.com/MICharisma/in_ear_monitor.git", ref: "8c5234ec4537fd89f16e2b5720b3e33ac128b611"

if ENV["SHARED_RATINGS_PATH"]
  gem "shared-ratings", path: ENV.fetch("SHARED_RATINGS_PATH"), require: ["shared-ratings", "shared_ratings/engine"]
else
  gem "shared-ratings", git: "https://github.com/MICharisma/rizz-integration.git", ref: "15da5663eae1644a807d2dda21f2aaed69e9db06", glob: "packages/shared-ratings/*.gemspec", require: ["shared-ratings", "shared_ratings/engine"]
end

if ENV["RIZZ_AUTH_PATH"] && !ENV["RIZZ_AUTH_PATH"].empty?
  gem "rizz-auth", path: ENV.fetch("RIZZ_AUTH_PATH")
else
  gem "rizz-auth", git: "https://github.com/MICharisma/rizz-integration.git", ref: "72ce12caf426f699d2f995bb6781eb0fd3c98fcb", glob: "packages/rizz-auth/*.gemspec"
end

gem "engagements", git: "https://github.com/MICharisma/engagements.git", ref: "335082377c6ef4b5303870b228cef542feb6d35a"
if ENV["SHOUT_OUTS_PATH"] && !ENV["SHOUT_OUTS_PATH"].empty?
  gem "shout_outs", path: ENV.fetch("SHOUT_OUTS_PATH")
else
  gem "shout_outs", git: "https://github.com/MICharisma/shout_outs.git", ref: "f5722331283f954603ad696a32c6f19652162859"
end
if ENV["MIXING_BOARD_PATH"] && !ENV["MIXING_BOARD_PATH"].empty?
  gem "mixing_board", path: ENV.fetch("MIXING_BOARD_PATH")
else
  gem "mixing_board", git: "https://github.com/MICharisma/mixing_board.git", ref: "3fd3d3744a68a384abfc1b2dfac032361e78d21e"
end

if ENV["LOUD_SPEAKING_MODULE_PATH"] && !ENV["LOUD_SPEAKING_MODULE_PATH"].empty?
  gem "loud_speaking_module", path: ENV.fetch("LOUD_SPEAKING_MODULE_PATH")
else
  gem "loud_speaking_module", git: "https://github.com/MICharisma/loud_speaking_module.git", ref: "b53799bf43d7795dd871ffdcfd311b60e6ea8320"
end

if ENV["TIER_LISTS_PATH"] && !ENV["TIER_LISTS_PATH"].empty?
  gem "tier_lists", path: ENV.fetch("TIER_LISTS_PATH")
else
  gem "tier_lists", git: "https://github.com/MICharisma/tier_lists.git", ref: "fb361564fa75fc00754810b77fa557d654c7ccf1"
end

# Bundle edge Rails instead: gem "rails", github: "rails/rails", branch: "main"
gem "rails", "~> 8.1.4", ">= 8.1.4.1"
# The modern asset pipeline for Rails [https://github.com/rails/propshaft]
gem "propshaft"
# Use postgresql as the database for Active Record
gem "pg", "~> 1.1"
# Use the Puma web server [https://github.com/puma/puma]
gem "puma", ">= 5.0"
# Use JavaScript with ESM import maps [https://github.com/rails/importmap-rails]
gem "importmap-rails"
gem "phlex-rails", "~> 2.4"
gem "nitro_kit", "~> 2.0"
# Hotwire's SPA-like page accelerator [https://turbo.hotwired.dev]
gem "turbo-rails"
# Hotwire's modest JavaScript framework [https://stimulus.hotwired.dev]
gem "stimulus-rails"
# Build JSON APIs with ease [https://github.com/rails/jbuilder]
gem "jbuilder"

# Use Active Model has_secure_password [https://guides.rubyonrails.org/active_model_basics.html#securepassword]
# gem "bcrypt", "~> 3.1.7"

# Windows does not include zoneinfo files, so bundle the tzinfo-data gem
gem "tzinfo-data", platforms: %i[ windows jruby ]

# Use the database-backed adapters for Rails.cache, Active Job, and Action Cable
gem "solid_cache"
gem "solid_queue"
gem "solid_cable"

# Reduces boot times through caching; required in config/boot.rb
gem "bootsnap", require: false

# Deploy this application anywhere as a Docker container [https://kamal-deploy.org]
gem "kamal", require: false

# Add HTTP asset caching/compression and X-Sendfile acceleration to Puma [https://github.com/basecamp/thruster/]
gem "thruster", require: false

# Use Active Storage variants [https://guides.rubyonrails.org/active_storage_overview.html#transforming-images]
# gem "image_processing", "~> 1.2"

gem 'pagy', '~> 43.6'

# Authentication
gem 'devise', '~> 5.0'
gem "omniauth-google-oauth2", "~> 1.2"
gem "omniauth-rails_csrf_protection", "~> 2.0"
gem "ahoy_matey", "~> 5.5"
gem "jwt", "~> 3.3"

group :development, :test do
  # See https://guides.rubyonrails.org/debugging_rails_applications.html#debugging-with-the-debug-gem
  gem "debug", platforms: %i[ mri windows ], require: "debug/prelude"

  # Static analysis for security vulnerabilities [https://brakemanscanner.org/]
  gem "brakeman", require: false

  # Omakase Ruby styling [https://github.com/rails/rubocop-rails-omakase/]
  gem "rubocop-rails-omakase", require: false
end

group :development, :test do
  gem 'rspec-rails', '~> 8.0'
  gem 'factory_bot_rails', '~> 6.5'
  gem 'faker', '~> 3.8'
  gem 'oaken', '~> 1.0'
end

group :test do
  gem 'capybara', '~> 3.40'
  gem 'selenium-webdriver', '~> 4.49'
  gem 'shoulda-matchers', '~> 8.0'
  gem 'rails-controller-testing', '~> 1.0'
  gem 'simplecov', '~> 1.3', require: false
  gem 'rails-jsdom', '~> 0.5.0'
  gem 'insta', '~> 0.3.0', require: false
end

group :development do
  # Use console on exceptions pages [https://github.com/rails/web-console]
  gem "web-console"
end

gem "tailwindcss-rails", "~> 4.6"

gem "nokogiri", "~> 1.19"

gem "ransack", "~> 6.1"

gem "stripe"
gem "prawn", "~> 2.5"
gem "csv"
gem "aws-sdk-s3", require: false
if ENV["MAIN_CHARACTER_CLIENT_PATH"] && !ENV["MAIN_CHARACTER_CLIENT_PATH"].empty?
  gem "main_character-client", path: ENV.fetch("MAIN_CHARACTER_CLIENT_PATH")
else
  gem "main_character-client", git: "https://github.com/MICharisma/main_character.git", ref: "6d10a752b9cf00f49a2fc870f79e8fc8a24e891f", glob: "clients/main_character-client/*.gemspec"
end

gem "postshiba", git: "https://github.com/postshiba/postshiba-ruby.git", ref: "87c93924549c136c94b0285c8e0ffc7c07c4624c"
