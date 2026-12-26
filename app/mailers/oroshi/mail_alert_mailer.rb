# frozen_string_literal: true

class Oroshi::MailAlertMailer < ApplicationMailer
  def alert(body)
    to = Oroshi.configuration.mail_alert_to
    mail(to: to, from: ENV.fetch("MAIL_SENDER", to), subject: t("oroshi.mail_guard.subject"),
         body: body, content_type: "text/plain")
  end
end
