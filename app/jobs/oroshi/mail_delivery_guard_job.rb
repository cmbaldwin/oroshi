# frozen_string_literal: true

# Watches the invoice mail pipeline and alerts Oroshi.configuration.mail_alert_to.
# Read-only. Also raises, so the host's error tracking records a fault even when
# mail delivery itself is what broke. Does nothing while no address is set.
class Oroshi::MailDeliveryGuardJob < ApplicationJob
  queue_as :default

  OVERDUE_AFTER = 1.hour
  STALLED_AFTER = 30.minutes
  THROTTLE = 1.hour
  # Key of the recurring Oroshi::MailerJob task; hosts must schedule it under this name.
  TASK_KEY = "oroshi_mail_check_and_send"
  MAX_IDS_IN_ALERT = 10

  class Alert < StandardError; end

  def perform
    return if Oroshi.configuration.mail_alert_to.blank?

    conditions = collect.reject { |kind, _| Rails.cache.exist?(cache_key(kind)) }
    return if conditions.empty?

    body = conditions.map(&:last).join("\n")
    # Throttle before mailing: if the cache can't store it, stay quiet rather
    # than risk a mail storm. The raise below still reports the fault.
    notify(body) if conditions.map { |kind, _| Rails.cache.write(cache_key(kind), true, expires_in: THROTTLE) }.all?
    raise Alert, body
  end

  # Public so tests can stand in for the queue database. Unreadable queue tables
  # count as never run, i.e. stalled rather than healthy.
  def last_mail_run_at
    SolidQueue::RecurringExecution.where(task_key: TASK_KEY).maximum(:run_at)
  rescue StandardError => e
    Rails.logger.warn("mail guard: cannot read #{TASK_KEY} executions: #{e.class}: #{e.message}")
    nil
  end

  private

  def collect
    found = []
    ids = Oroshi::Invoice.unsent.where("send_at < ?", OVERDUE_AFTER.ago).order(:id).ids
    if ids.any?
      listed = ids.first(MAX_IDS_IN_ALERT).join(", ")
      listed += " (+#{ids.size - MAX_IDS_IN_ALERT})" if ids.size > MAX_IDS_IN_ALERT
      found << [ :overdue_invoice, I18n.t("oroshi.mail_guard.overdue", number: ids.size, ids: listed) ]
    end

    last = last_mail_run_at
    if last.nil? || last < STALLED_AFTER.ago
      time = last ? last.iso8601 : I18n.t("oroshi.mail_guard.never")
      found << [ :stalled_mail_run, I18n.t("oroshi.mail_guard.stalled", task: TASK_KEY, time: time) ]
    end
    found
  end

  def notify(body)
    Oroshi::MailAlertMailer.alert(body).deliver_now
  rescue StandardError => e
    # The raise in #perform is the fault signal; a failing alert must not hide it.
    Rails.logger.error("mail guard: alert mail failed: #{e.class}: #{e.message}")
  end

  def cache_key(kind)
    "oroshi/mail_delivery_guard/#{kind}"
  end
end
