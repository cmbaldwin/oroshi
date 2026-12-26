# frozen_string_literal: true

class Oroshi::InvoiceJob < ApplicationJob
  queue_as :default

  # Says so on the message instead of leaving it pending. Joins that were not
  # re-rendered keep their old files, but are marked incomplete so the mailer
  # never sends them as the new invoice.
  rescue_from(StandardError) do |error|
    @unrefreshed&.each { |join| join.update_columns(completed: false) }
    @message&.update(state: nil, message: I18n.t("oroshi.invoices.messages.create_failed"))
    @invoice&.broadcast_replace
    raise error
  end

  def perform(invoice_id, message_id, paper = nil)
    @message = Oroshi::JobMessage.find(message_id)
    @invoice = invoice = Oroshi::Invoice.find(invoice_id)

    @paper = paper || invoice.paper
    create_or_refresh_invoices(invoice)
    # Replace the invoice frame so pages showing spinners pick up the finished PDFs.
    invoice.broadcast_replace if invoice.respond_to?(:broadcast_replace)
    @message&.update(state: true, message: I18n.t("oroshi.invoices.messages.created"))
  end

  private

  def create_or_refresh_invoices(invoice)
    joins = invoice.invoice_supplier_organizations.to_a
    @unrefreshed = joins.dup

    joins.each do |join|
      # Render everything before touching the old files, so a failure keeps them.
      pdfs = %w[organization supplier].map do |invoice_format|
        password = SecureRandom.hex(4)
        [ invoice_format, password, generate_pdf(invoice, join, invoice_format, password) ]
      end

      reset_join(join)
      passwords = pdfs.to_h do |invoice_format, password, pdf|
        invoice_record = join.invoices.attach(
          io: pdf,
          content_type: "application/pdf",
          filename: filename(invoice, join, invoice_format)
        ).last
        invoice_record.save!
        [ invoice_record.id, password ]
      end
      join.update!(passwords: passwords, completed: true)
      @unrefreshed.delete(join)
    end
  end

  def reset_join(join)
    join.transaction do
      join.invoices.purge
      join.update!(passwords: {})
      join.completed = false
    end
  end

  def generate_pdf(invoice, join, invoice_format, password)
    pdf = Oroshi::Documents::Invoice.new(
      invoice.start_date,
      invoice.end_date,
      supplier_organization: join.supplier_organization.id,
      invoice_format: invoice_format,
      layout: invoice.invoice_layout,
      invoice_date: invoice.invoice_date,
      password: password,
      paper: @paper
    )
    StringIO.new pdf.render
  end

  def filename(invoice, join, invoice_format)
    template_name = I18n.t("oroshi.invoices.messages.filename_formats.#{invoice_format == 'organization' ? 'organization' : 'supplier'}")
    "#{join.supplier_organization.entity_name} (#{invoice.start_date} ~ #{invoice.end_date}) - #{template_name}.pdf".squish
  end
end
