# frozen_string_literal: true

source "https://rubygems.org"

ruby file: ".ruby-version"

gemspec

group :development do
  gem "bundler-audit", "~> 0.9"
  gem "lefthook", "~> 2.3"
  gem "reek", "~> 6.6"
  gem "rubocop", "~> 1.92"
  gem "rubocop-performance", "~> 1.27"
  gem "rubocop-rake", "~> 0.7"
  gem "rubocop-rspec", "~> 3.10"
  gem "rubocop-shopify", "~> 3.1"
  gem "rubocop-thread_safety", "~> 0.8"
end

group :development, :test do
  gem "rake", "~> 13.4"
  gem "rspec", "~> 3.13"
  gem "simplecov", "~> 1.3", require: false
  gem "webmock", "~> 3.37"
end
