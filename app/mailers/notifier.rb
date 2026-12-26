class Notifier < ActionMailer::Base
  default from: ENV.fetch("MAIL_FROM", "rexaminator <no-reply@rexaminator>")

  def feedback_notification(feedback)
    @feedback = feedback
    mail(to: ENV.fetch("ADMIN_EMAIL", "admin@rexaminator"), subject: "New feedback")
  end
end
