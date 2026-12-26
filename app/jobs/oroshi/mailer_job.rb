# frozen_string_literal: true

class Oroshi::MailerJob < ApplicationJob
  queue_as :default

  # Never render and mail at once. The shared group makes the key span both jobs.
  limits_concurrency key: "oroshi_invoice_mail", group: "oroshi_invoice", duration: 15.minutes

  def perform(invoice_id = nil, message_id = nil)
    if invoice_id.nil?
      send_all_unsent
    else
      invoice = Oroshi::Invoice.find(invoice_id)
      message = Oroshi::JobMessage.find(message_id)
      send_invoices(invoice, message)
    end
  end

  private

  def send_all_unsent
    Oroshi::Invoice.unsent.each do |invoice|
      send_invoices(invoice)
    end
  end

  def send_invoices(invoice, message = nil)
    if send_invoice_notifications(invoice)
      invoice.sent_at = Time.zone.now
      invoice.save
      message&.state = true
      message&.message = I18n.t("oroshi.invoices.messages.mail_sent")
    else
      message&.state = false
      message&.message = I18n.t("oroshi.invoices.messages.mail_failed")
    end
    message&.save
    invoice.broadcast_replace if invoice.respond_to?(:broadcast_replace)
  end

  def send_invoice_notifications(invoice)
    invoice.invoice_supplier_organizations.each do |invoice_supplier_organization|
      # Retrying a half-sent invoice must not mail the same organization twice.
      # A fully sent invoice (invoice.sent_at set) is a deliberate resend.
      # An edit can mark it incomplete while this run is under way, so re-read it.
      invoice_supplier_organization.reload if invoice_supplier_organization.respond_to?(:reload)
      next if invoice.sent_at.nil? && invoice_supplier_organization.sent_at && invoice_supplier_organization.completed
      next if send_invoice_notification(invoice_supplier_organization)

      Rails.logger.error("Failed to send email for invoice: #{invoice.id}")
      Rails.logger.error(invoice.errors.full_messages)
      return false
    end
  end

  def send_invoice_notification(invoice_supplier_organization)
    unless invoice_supplier_organization.completed
      Rails.logger.error(
        "Error trying to send an incomplete invoice_supplier_organization: #{invoice_supplier_organization.id}"
      )
      return false
    end

    id = invoice_supplier_organization.id
    supplier_email = invoice_supplier_organization.supplier_organization.email

    # Log when sending to company instead of supplier (no supplier email)
    if supplier_email.blank?
      Rails.logger.info(
        "Sending invoice_supplier_organization #{id} to company email: " \
        "supplier organization '#{invoice_supplier_organization.supplier_organization.entity_name}' has no email"
      )
    end

    mail = Oroshi::InvoiceMailer.invoice_notification(id)
    if mail.deliver_now
      invoice_supplier_organization.sent_at = Time.zone.now
      invoice_supplier_organization.completed = true
      invoice_supplier_organization.save
    else
      Rails.logger.error("Failed to send email for invoice_supplier_organization: #{id}")
      Rails.logger.error(mail.errors.full_messages)
      Rails.logger.error(invoice_supplier_organization.errors.full_messages)
      false
    end
  rescue StandardError => e
    Rails.error.report(e)
    Rails.logger.error("Failed to send email for invoice_supplier_organization: #{id}: #{e.class}: #{e.message}")
    false
  end
end
