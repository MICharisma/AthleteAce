source "https://rubygems.org"

gem "mcp", "~> 1.6"
gem "terminalwire", "~> 2.0", require: "terminalwire/v2/rails"

if ENV["ROLL_CALL_PATH"]
  gem "roll_call", path: ENV.fetch("ROLL_CALL_PATH")
else
  gem "roll_call", git: "https://github.com/MICharisma/roll_call.git", ref: "194e5a621fcc003e94c5e7e98bd3a550344c03c3"
end

gem "in_ear_monitor", git: "https://github.com/MICharisma/in_ear_monitor.git", ref: "8c5234ec4537fd89f16e2b5720b3e33ac128b611"

if ENV["SHARED_RATINGS_PATH"]
  gem "shared-ratings", path: ENV.fetch("SHARED_RATINGS_PATH"), require: ["shared-ratings", "shared_ratings/engine"]
else
  gem "shared-ratings", git: "https://github.com/MICharisma/main-character-integration.git", ref: "1024efd85990cb980c97e861cd2defbe9d260ac0", glob: "packages/shared-ratings/*.gemspec", require: ["shared-ratings", "shared_ratings/engine"]
end

if ENV["RIZZ_AUTH_PATH"] && !ENV["RIZZ_AUTH_PATH"].empty?
  gem "rizz-auth", path: ENV.fetch("RIZZ_AUTH_PATH")
else
  gem "rizz-auth", git: "https://github.com/MICharisma/main-character-integration.git", ref: "72ce12caf426f699d2f995bb6781eb0fd3c98fcb", glob: "packages/rizz-auth/*.gemspec"
end

gem "engagements", git: "https://github.com/MICharisma/engagements.git", ref: "e2366a8038803655f01e12aa454213c4d0fae267"
if ENV["SHOUT_OUTS_PATH"] && !ENV["SHOUT_OUTS_PATH"].empty?
  gem "shout_outs", path: ENV.fetch("SHOUT_OUTS_PATH")
else
  gem "shout_outs", git: "https://github.com/MICharisma/shout_outs.git", ref: "0c4f9f0f67724d649065f70954584b7d513811ea"
end
if ENV["MIXING_BOARD_PATH"] && !ENV["MIXING_BOARD_PATH"].empty?
  gem "mixing_board", path: ENV.fetch("MIXING_BOARD_PATH")
else
  gem "mixing_board", git: "https://github.com/MICharisma/mixing_board.git", ref: "4d4d07d524a0c4031182f82ed3f0b577cc4e591a"
end

if ENV["LOUD_SPEAKING_MODULE_PATH"] && !ENV["LOUD_SPEAKING_MODULE_PATH"].empty?
  gem "loud_speaking_module", path: ENV.fetch("LOUD_SPEAKING_MODULE_PATH")
else
  gem "loud_speaking_module", git: "https://github.com/MICharisma/loud_speaking_module.git", ref: "b53799bf43d7795dd871ffdcfd311b60e6ea8320"
end

if ENV["TIER_LISTS_PATH"] && !ENV["TIER_LISTS_PATH"].empty?
  gem "tier_lists", path: ENV.fetch("TIER_LISTS_PATH")
else
  gem "tier_lists", git: "https://github.com/MICharisma/tier_lists.git", ref: "31e45d77834ebf3f050a9ecdb07054b10419039d"
end

gem "rails", "~> 8.1.4", ">= 8.1.4.1"
gem "propshaft"
gem "pg", "~> 1.1"
gem "puma", ">= 5.0"
gem "importmap-rails"
gem "phlex-rails", "~> 3.0"
gem "meta-tags"
gem "nitro_kit", "~> 2.0"
gem "turbo-rails"
gem "stimulus-rails"
gem "jbuilder"

gem "tzinfo-data", platforms: %i[ windows jruby ]

gem "solid_cache"
gem "solid_queue"
gem "solid_cable"

gem "bootsnap", require: false

gem "kamal", require: false

gem "thruster", require: false

gem 'pagy', '~> 43.6'

gem 'devise', '~> 5.0'
gem "omniauth-google-oauth2", "~> 1.2"
gem "omniauth-rails_csrf_protection", "~> 2.0"
gem "ahoy_matey", "~> 5.5"
gem "jwt", "~> 2.7"
gem "rails_pulse", "~> 0.5.0"

group :development, :test do
  gem "debug", platforms: %i[ mri windows ], require: "debug/prelude"

  gem "brakeman", require: false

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
  gem "web-console"
end

gem "tailwindcss-rails", "~> 4.6"

gem "nokogiri", "~> 1.19"

gem "ransack", "~> 6.1"

gem "stripe"
if ENV["SIGNAL_CHAIN_LINK_PATH"] && !ENV["SIGNAL_CHAIN_LINK_PATH"].empty?
  gem "signal_chain_link", path: ENV.fetch("SIGNAL_CHAIN_LINK_PATH")
else
  gem "signal_chain_link", git: "https://github.com/MICharisma/signal_chain_link.git", ref: "bc5d36f65b0dbcf7e2b14902085049a48158c95c"
end

gem "prawn", "~> 2.5"
gem "csv"
gem "aws-sdk-s3", require: false
if ENV["MAIN_CHARACTER_CLIENT_PATH"] && !ENV["MAIN_CHARACTER_CLIENT_PATH"].empty?
  gem "main_character-client", path: ENV.fetch("MAIN_CHARACTER_CLIENT_PATH")
else
  gem "main_character-client", git: "https://github.com/MICharisma/main_character.git", ref: "6d10a752b9cf00f49a2fc870f79e8fc8a24e891f", glob: "clients/main_character-client/*.gemspec"
end

gem "postshiba", git: "https://github.com/postshiba/postshiba-ruby.git", ref: "87c93924549c136c94b0285c8e0ffc7c07c4624c"

gem "stage_direction", git: "https://github.com/MICharisma/stage_direction.git", ref: "913419f4450ea6dd4d1bbb5df6a7aec056116054"
