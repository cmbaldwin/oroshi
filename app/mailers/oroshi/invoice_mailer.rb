# frozen_string_literal: true

class Oroshi::InvoiceMailer < ApplicationMailer
  require "open-uri"

  def invoice_notification(invoice_supplier_organization_id)
    @invoice_supplier_organization = Oroshi::Invoice::SupplierOrganization.find(invoice_supplier_organization_id)
    @header = header.gsub("\n", "<br>").strip
    @company_info = company_info
    process_attachments

    supplier_email = @invoice_supplier_organization.supplier_organization.email
    company_email = Setting.find_by(name: "oroshi_company_settings")&.settings&.dig("mail")

    # If supplier has no email, send to company as primary recipient
    # Otherwise, send to supplier with company as CC
    if supplier_email.blank?
      mail(to: company_email,
           from: default_from,
           subject: subject.gsub("\n", " ").strip,
           template_path: "oroshi/invoices/mailer")
    else
      mail(to: supplier_email,
           from: default_from,
           cc: company_email,
           subject: subject.gsub("\n", " ").strip,
           template_path: "oroshi/invoices/mailer")
    end
  end

  def process_attachments
    @invoice_supplier_organization.invoices.each do |invoice|
      invoice.blob.open do |file|
        attachments[invoice.blob.filename.to_s] = file.read
      end
    end
  end

  # Only what the company settings contain: never fall back to another company's details.
  def company_info
    settings = Setting.find_by(name: "oroshi_company_settings")&.settings || {}
    lines = []
    lines << "<b>#{ERB::Util.html_escape(settings['name'])}</b>" if settings["name"].present?
    if settings["postal_code"].present?
      lines << ERB::Util.html_escape(t("mailers.invoices.postal_code", postal_code: settings["postal_code"]))
    end
    lines << ERB::Util.html_escape(settings["address"]) if settings["address"].present?
    phone_and_fax = phone_and_fax(settings["phone"], settings["fax"])
    lines << phone_and_fax if phone_and_fax.present?
    lines << ERB::Util.html_escape(t("mailers.invoices.mail", mail: settings["mail"])) if settings["mail"].present?
    lines.map { |line| "#{line}<br>" }.join("\n")
  end

  def phone_and_fax(phone, fax)
    [ ("TEL #{ERB::Util.html_escape(phone)}" if phone.present?),
      ("FAX #{ERB::Util.html_escape(fax)}" if fax.present?) ].compact.join("<br>")
  end

  private

  def default_from
    ENV.fetch("MAIL_SENDER", nil) || Setting.find_by(name: "oroshi_company_settings")&.settings&.dig("mail")
  end

  def date_range_string
    invoice = @invoice_supplier_organization.invoice
    [ invoice.start_date, invoice.end_date ].map { |date| l(date, format: :long) }.join(" \u301C ")
  end

  def subject
    company_name = Setting.find_by(name: "oroshi_company_settings")&.settings&.dig("name")
    supplier_organization = @invoice_supplier_organization.supplier_organization
    text = t("mailers.invoices.subject", micro_region: supplier_organization.micro_region, date_range: date_range_string)
    company_name.present? ? "#{company_name} \u30FC #{text}" : text
  end

  def header
    supplier_organization = @invoice_supplier_organization.supplier_organization
    [ ERB::Util.html_escape(supplier_organization.entity_name),
      ERB::Util.html_escape("(#{supplier_organization.subregion} - #{supplier_organization.micro_region} )"),
      ERB::Util.html_escape(t("mailers.invoices.header", date_range: date_range_string)) ].join("\n")
  end
end
