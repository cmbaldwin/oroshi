# frozen_string_literal: true

class Oroshi::InvoicesController < Oroshi::ApplicationController
  before_action :set_invoice, only: %i[show edit update destroy send_mail_now mail_notification_preview]
  before_action :set_invoice_with_params, only: %i[create]
  before_action :setup_show_invoice, only: %i[show edit create update]

  # GET /oroshi/invoice
  def index
    @invoices = Oroshi::Invoice.order(created_at: :desc).paginate(page: params[:page], per_page: 10)
  end

  # GET /oroshi/invoice/1
  def show; end

  # GET /oroshi/invoice/1/edit
  def edit
    render_modal
  end

  # POST /oroshi/invoice
  def create
    if @invoice.save
      process_invoice
      render_modal
    else
      render partial: "invoice", status: :unprocessable_entity
    end
  end

  # GET /oroshi/invoices/preview
  # Renders the preview PDF in-request and opens it inline (the link targets a new tab).
  # funabiki-online handed this to InvoicePreviewJob + a Message record; the engine has
  # no Message model to deliver the file through, so the job result was unreachable.
  def preview
    start_date, end_date, supplier_organization, invoice_format, layout =
      preview_params.values_at(:start_date, :end_date, :supplier_organization, :invoice_format, :layout)
    return head :bad_request if [ start_date, end_date, supplier_organization ].any?(&:blank?)

    pdf = Oroshi::Documents::Invoice.new(Date.parse(start_date), Date.parse(end_date),
                                         supplier_organization: supplier_organization,
                                         invoice_format: invoice_format, layout: layout,
                                         paper: document_paper)
    entity_name = Oroshi::SupplierOrganization.find(supplier_organization).entity_name
    send_data pdf.render, filename: "#{entity_name} #{t("oroshi.documents.invoice.kind")} (#{start_date} ~ #{end_date}) - #{invoice_format}.pdf".squish,
                          type: "application/pdf", disposition: "inline"
  end

  # PATCH/PUT /oroshi/invoice/1
  def update
    # Marked in the same transaction, so the mailer can't send the old PDFs as
    # the edited invoice while the job is still queued.
    saved = Oroshi::Invoice.transaction do
      # The lock and touch make a running InvoiceJob see the edit, even one that
      # only changed associations.
      @invoice.lock!
      next false unless @invoice.update(parsed_invoice_params)

      @invoice.invoice_supplier_organizations.update_all(completed: false)
      @invoice.touch
    end
    if saved
      process_invoice
      render_modal
    else
      render partial: "invoice", status: :unprocessable_entity
    end
  end

  # DELETE /oroshi/invoice/1
  def destroy
    @invoice.destroy
  end

  # GET /oroshi/invoices/:id/send_mail_now
  def send_mail_now
    # create_message(model, state, message_text, data)
    message = create_message("send_oroshi_invoice_mail", false,
                             t("oroshi.invoices.messages.sending_now"), { oroshi_invoice_id: @invoice.id })
    Oroshi::MailerJob.perform_later(@invoice.id, message&.id)
    # The link lives inside the invoice turbo-frame: answer with that frame so it
    # doesn't show "Content missing". The job re-broadcasts the frame once sent.
    render partial: "oroshi/invoices/invoice", locals: { invoice: @invoice }
  end

  # GET /oroshi/invoices/:id/mail_notification_preview
  def mail_notification_preview
    @mails = {}
    @invoice.invoice_supplier_organizations.each do |join|
      mail = Oroshi::InvoiceMailer.invoice_notification(join.id)

      # Extract the HTML part from the multipart email
      if mail.multipart?
        html_part = mail.parts.find { |part| part.content_type.include?("text/html") }
        decoded_body = html_part.body.decoded.force_encoding("UTF-8") if html_part
      else
        decoded_body = mail.body.decoded.force_encoding("UTF-8")
      end

      # Extract the body style and the HTML
      doc = Nokogiri::HTML(decoded_body)
      body_style = doc.at_css("body")&.[]("style")
      html = decoded_body.html_safe

      # Extract attachments
      attachments = []
      if mail.multipart?
        mail.attachments.each do |attachment|
          attachments << attachment.filename
        end
      end

      @mails[join.supplier_organization.entity_name] = [ body_style, html, attachments ]
    end
    render partial: "oroshi/invoices/modal/mail_notification_preview"
  end

  private

  def render_modal
    respond_to do |format|
      format.turbo_stream do
        render "oroshi/supplies/modal/replace_supply_modal",
               locals: { path: "oroshi/supplies/modal/supply_invoice_actions" }
      end
      format.html do
        render partial: "oroshi/supplies/modal/frame_wrapper",
               locals: { path: "oroshi/supplies/modal/supply_invoice_actions" }
      end
    end
  end

  # Use callbacks to share common setup or constraints between actions.
  def set_invoice
    id = params[:id] || params[:invoice_id]
    @invoice = id ? Oroshi::Invoice.find(id) : Oroshi::Invoice.new
    @supplier_organizations = Oroshi::SupplierOrganization.active.by_supplier_count
  end

  def invoice_params
    oroshi_params(:invoice)
          .permit(:start_date, :end_date, :send_email, :send_at, :invoice_layout,
                  supplier_organization_ids: [], supply_date_ids: [])
  end

  def parsed_invoice_params
    parsed_params = invoice_params.dup
    parsed_params[:paper] = document_paper if params.key?(:paper)
    invoice_params[:send_at].present? &&
      parsed_params[:send_at] = parse_send_at(invoice_params[:send_at])
    parsed_params
  end

  # Japanese datetime from the picker, or ISO from datetime-local / API callers.
  def parse_send_at(value)
    Time.zone.strptime(value, "%Y\u5E74%m\u6708%d\u65E5 %H:%M")
  rescue ArgumentError
    Time.zone.parse(value)
  end

  def set_invoice_with_params
    @invoice = Oroshi::Invoice.new(parsed_invoice_params)
  end

  def setup_show_invoice
    @supply_dates = Oroshi::SupplyDate.find(@invoice.supply_date_ids)
    # A malformed or partial submission has no usable range yet; the form shows its
    # validation errors instead of raising "cannot convert endless range to an array".
    @dates =
      if @invoice.start_date && @invoice.end_date
        [ *@invoice.start_date..@invoice.end_date ].map(&:to_s)
      else
        []
      end
    @supplier_organizations = Oroshi::SupplierOrganization.active.by_supplier_count
  end

  def process_invoice
    message = invoice_message
    Oroshi::InvoiceJob
      .perform_later(@invoice.id, message&.id, @invoice.paper)
  end

  def invoice_message
    data = {
      invoice_id: @invoice.id
    }
    create_message("oroshi_invoice", false, t("oroshi.invoices.messages.creating"), data)
  end

  # Optional paper size ("a4" or "b4") for the generated PDFs; blank means the default (A4).
  def document_paper
    Oroshi::TypstRenderer::PAPERS.key?(params[:paper].to_s.to_sym) ? params[:paper].to_s : nil
  end

  def preview_params
    params.permit(:start_date, :end_date, :supplier_organization, :invoice_format, :layout)
  end

  # Progress record for hosts that define a Message model (funabiki-online); nil otherwise.
  def create_message(model, _state, message_text, data)
    Oroshi::JobMessage.create(user_id: current_user&.id, model: model, message: message_text, data: data)
  end
end
