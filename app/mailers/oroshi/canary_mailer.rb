# frozen_string_literal: true

# Proves the configured delivery method, attachments included, after a deploy.
# The address is always given by hand, never read from the database.
class Oroshi::CanaryMailer < ApplicationMailer
  def canary(address)
    sent_at = Time.current.iso8601
    attachments["canary.txt"] = { mime_type: "text/plain", content: "mail canary #{sent_at}\n" }
    mail(to: address, from: ENV.fetch("MAIL_SENDER", address), subject: t("oroshi.mail_canary.subject", time: sent_at),
         body: t("oroshi.mail_canary.body", time: sent_at))
  end
end
