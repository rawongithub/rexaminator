require_relative "boot"
require "rails"
require "active_model/railtie"
require "active_job/railtie"
require "active_record/railtie"
require "action_controller/railtie"
require "action_mailer/railtie"
require "action_view/railtie"
require "rails/test_unit/railtie"
Bundler.require(*Rails.groups)

module Rexaminator
  class Application < Rails::Application
    config.load_defaults 8.1
    config.filter_parameters += %i[password token secret]
    config.session_store :cookie_store, key: "_rexaminator", expire_after: 1.hour
    config.action_mailer.default_url_options = { host: ENV.fetch("APP_HOST", "localhost:3000") }
  end
end
