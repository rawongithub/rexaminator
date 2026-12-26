Rails.application.configure do
  config.eager_load = false
  config.action_controller.allow_forgery_protection = false
  config.action_mailer.delivery_method = :test
  config.active_job.queue_adapter = :test
  config.action_dispatch.show_exceptions = :rescuable
end
