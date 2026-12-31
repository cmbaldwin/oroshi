# frozen_string_literal: true

class Oroshi::InvoiceJob < ApplicationJob
  queue_as :default

  # Never render and mail at once. The shared group makes the key span both jobs.
  limits_concurrency key: "oroshi_invoice_mail", group: "oroshi_invoice", duration: 15.minutes

  # Says so on the message instead of leaving it pending. Unfinished joins stay
  # incomplete: their old files remain downloadable but are never mailed.
  rescue_from(StandardError) do |error|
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
    joins.each { |join| join.update_columns(completed: false) }
    joins.each { |join| refresh(invoice, join) }
  end

  # The old files go only once the new ones are uploaded and attached. The new
  # documents have not been mailed to anyone, so sent_at is cleared.
  def refresh(invoice, join)
    uploads = %w[organization supplier].map do |invoice_format|
      password = SecureRandom.hex(4)
      blob = ActiveStorage::Blob.create_and_upload!(
        io: generate_pdf(invoice, join, invoice_format, password),
        content_type: "application/pdf",
        filename: filename(invoice, join, invoice_format)
      )
      [ blob, password ]
    end

    old = join.invoices.attachments.to_a
    current = join.transaction do
      # Edited while rendering: these PDFs hold old data. The edit queued its own job.
      next false unless unchanged?(invoice)

      passwords = uploads.to_h { |blob, password| [ join.invoices.attach(blob).last.id, password ] }
      join.update!(passwords: passwords, completed: true, sent_at: nil)
    end
    (current ? old : uploads.map(&:first)).each(&:purge_later)
  end

  # Locks the row against a concurrent edit (on SQLite the write transaction does).
  def unchanged?(invoice)
    Oroshi::Invoice.lock.find(invoice.id).updated_at == invoice.updated_at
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
