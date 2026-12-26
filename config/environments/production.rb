Rails.application.configure do
  config.eager_load = true
  config.force_ssl = true
  config.action_mailer.default_url_options = { host: ENV.fetch("APP_HOST", "localhost"), protocol: "https" }
  config.active_job.queue_adapter = :delayed_job
  config.log_level = :info
end
