source 'https://rubygems.org'
git_source(:github) { |repo| "https://github.com/#{repo}.git" }

ruby file: '.ruby-version'

# Metadata presenter - if you need to be on development you can uncomment
# one of these lines:
# gem 'metadata_presenter',
#     github: 'ministryofjustice/fb-metadata-presenter',
#     branch: 'test-footer-partial'
# gem 'metadata_presenter', path: '../fb-metadata-presenter'
gem 'metadata_presenter', '3.4.32'

# Stay on 2.2.0. In 2.3.0 the gem only saves the session when it thinks the
# data changed, but it doesn't notice edits made inside nested hashes, so
# answers get lost between pages.
# See https://github.com/rails/activerecord-session_store/pull/166
gem 'activerecord-session_store', '~> 2.3.0'
gem 'administrate', '~> 1.0'
gem 'aws-sdk-s3', '~> 1.245.1'
gem 'benchmark'
gem 'bootsnap', '>= 1.4.2', require: false
gem 'csv'
gem 'daemons'
gem 'delayed_job_active_record'
gem 'dotenv', '3.2.0'
gem 'faraday', '~> 2.15.1'
gem 'fb-jwt-auth', '0.10.0'
gem 'govspeak', '~> 8.0', '>= 8.0.0'
gem 'govuk-components', '~> 6.6'
gem 'govuk_design_system_formbuilder', '>= 5.13.0'
gem 'govuk_notify_rails', '~> 3.0.0'
gem 'hashie'
gem 'image_processing', '~> 2.2'
gem 'json', '< 3'
gem 'omniauth-auth0', '~> 3.2.0'
gem 'omniauth-rails_csrf_protection', '~> 2.0.0'
gem 'pg', '>= 0.18', '< 2.0'
gem 'puma', '~> 7.2'
gem 'rack', '3.2.8'
gem 'rails', '~> 8.1.4.1'
# Use Redis for Action Cable
gem 'redis', '~> 4.0'
gem 'rubyzip'
gem 'sass-rails', '>= 6'
gem 'sentry-delayed_job', '~> 7.3'
gem 'sentry-rails', '~> 7.3.0'
gem 'sentry-ruby', '~> 7.3'
gem 'shakapacker', '~> 10.3'
gem 'turbo-rails', '~> 2.0.0'
gem 'tzinfo-data'

group :development, :test do
  gem 'axe-core-rspec'
  gem 'brakeman'
  gem 'byebug', platforms: %i[mri mingw x64_mingw]
  gem 'capybara'
  gem 'capybara_accessible_selectors', git: 'https://github.com/citizensadvice/capybara_accessible_selectors', tag: 'v0.16.0'
  gem 'dotenv-rails', groups: %i[development test]
  gem 'factory_bot_rails', '~> 6.5.0'
  gem 'rspec_junit_formatter'
  gem 'rspec-rails', '>= 8.1.1'
  gem 'selenium-webdriver', '4.54.0'
  gem 'shoulda-matchers'
  gem 'simplecov'
  gem 'simplecov-console'
  gem 'site_prism', '~> 6.1'
  gem 'webmock', '~> 4.0.0'
end

group :development do
  gem 'better_errors'
  gem 'binding_of_caller'
  gem 'listen', '~> 3.10'
  gem 'rubocop'
  gem 'rubocop-govuk', '~> 6.0.0'
  gem 'ruby-lsp'
  gem 'spring'
  gem 'spring-watcher-listen', '~> 2.1.0'
  gem 'web-console', '>= 3.3.0'
end
