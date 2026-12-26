# frozen_string_literal: true

require "test_helper"

module Oroshi
  # Regression tests for the 供給ツールパネル (単価入力 / 仕切り作成) and invoice
  # endpoints, posting the param shapes the real forms produce.
  class SupplyToolPanelTest < ActionDispatch::IntegrationTest
    include PdfAssertions

    setup do
      @user = create(:user, :admin)
      sign_in @user

      @supplier_org = create(:oroshi_supplier_organization)
      @supplier = create(:oroshi_supplier, supplier_organization: @supplier_org)
      @supply_date = create(:oroshi_supply_date, date: Time.zone.today)
      @variation = @supplier.supply_type_variations.first
      @supply = create(:oroshi_supply, supply_date: @supply_date, supplier: @supplier,
                                       supply_type_variation: @variation,
                                       supply_reception_time: @supplier_org.supply_reception_times.first,
                                       quantity: 10, price: 0)
    end

    test "単価入力 form names its fields prices[...] (not [prices][...])" do
      get supply_price_actions_oroshi_supply_dates_path(supply_dates: [ @supply_date.date ]), as: :turbo_stream
      assert_response :ok
      assert_includes response.body, %(name="prices[#{@supplier_org.id}][0][supplier_ids][]")
      assert_includes response.body, %(name="prices[#{@supplier_org.id}][0][basket_prices][#{@variation.id}]")
      assert_not_includes response.body, 'name="[prices]'
    end

    test "単価入力 submit with the real form shape sets the price" do
      post set_supply_prices_oroshi_supply_dates_path(supply_dates: [ @supply_date.date ]),
           params: { prices: { @supplier_org.id.to_s => { "0" => {
             supplier_ids: [ "", @supplier.id.to_s ], basket_prices: { @variation.id.to_s => "1200" }
           } } } }, as: :turbo_stream
      assert_response :ok
      assert_equal 1200, @supply.reload.price.to_i
    end

    test "単価入力 submit accepts legacy [prices] keys" do
      post set_supply_prices_oroshi_supply_dates_path(supply_dates: [ @supply_date.date ]),
           params: "%5Bprices%5D%5B#{@supplier_org.id}%5D%5B0%5D%5Bsupplier_ids%5D%5B%5D=#{@supplier.id}" \
                   "&%5Bprices%5D%5B#{@supplier_org.id}%5D%5B0%5D%5Bbasket_prices%5D%5B#{@variation.id}%5D=900",
           headers: { "Content-Type" => "application/x-www-form-urlencoded",
                      "Accept" => "text/vnd.turbo-stream.html" }
      assert_response :ok
      assert_equal 900, @supply.reload.price.to_i
    end

    test "単価入力 submit without prices does not raise" do
      post set_supply_prices_oroshi_supply_dates_path(supply_dates: [ @supply_date.date ]), as: :turbo_stream
      assert_response :ok
    end

    test "仕切りプレビュー renders the Typst PDF inline in-request, honouring paper" do
      params = { start_date: @supply_date.date.to_s, end_date: @supply_date.date.to_s,
                 supplier_organization: @supplier_org.id, invoice_format: "organization", layout: "standard" }
      assert_not defined?(Oroshi::InvoicePreviewJob)
      get oroshi_w_path(params)
      assert_response :success
      assert_equal "application/pdf", response.media_type
      assert_match(/inline/, response.headers["Content-Disposition"])
      assert_pdf_paper response.body, :a4, :portrait

      get oroshi_w_path(params.merge(paper: "b4"))
      assert_pdf_paper response.body, :b4, :portrait
    end

    test "仕切りプレビュー link opens a new tab without Turbo" do
      get supply_invoice_actions_oroshi_supply_dates_path(supply_dates: [ @supply_date.date ]), as: :turbo_stream
      assert_response :ok
      assert_match(/<a target="_blank"[^>]*data-turbo="false"[^>]*href="[^"]*invoices\/preview/, response.body)
      assert_includes response.body, 'data-turbo="false"'
    end

    test "仕切り作成 works without a host Message model and the job completes" do
      Oroshi::JobMessage.stubs(:available?).returns(false)
      Oroshi::Documents::Invoice.any_instance.stubs(:render).returns("%PDF-1.4 stub")
      send_at = 1.day.from_now.strftime("%Y年%m月%d日 %H:%M")
      # Test env runs jobs inline, so InvoiceJob runs during the request.
      post oroshi_invoices_path, params: { invoice: {
        start_date: @supply_date.date, end_date: @supply_date.date, send_email: "1", send_at: send_at,
        invoice_layout: "standard", supplier_organization_ids: [ "", @supplier_org.id.to_s ],
        supply_date_ids: [ @supply_date.id.to_s ]
      } }, as: :turbo_stream
      assert_response :ok
      join = Oroshi::Invoice.last.invoice_supplier_organizations.first
      assert join.completed?
      assert_equal 2, join.invoices.count
    end

    test "send_mail_now answers with the invoice frame and works without Message" do
      Oroshi::JobMessage.stubs(:available?).returns(false)
      invoice = create(:oroshi_invoice, supply_dates: [ @supply_date ])
      Oroshi::MailerJob.expects(:perform_later).with(invoice.id, nil)
      get send_mail_now_oroshi_invoice_path(invoice), headers: { "Turbo-Frame" => "invoice_#{invoice.id}" }
      assert_response :ok
      assert_includes response.body, %(id="invoice_#{invoice.id}")
    end

    test "editing marks the documents stale and keeps the old files offered" do
      Oroshi::InvoiceJob.stubs(:perform_later)
      invoice = create(:oroshi_invoice, send_email: false, sent_at: nil, supply_dates: [ create(:oroshi_supply_date) ])
      join = invoice.invoice_supplier_organizations.first
      join.invoices.attach(io: StringIO.new("%PDF"), filename: "old.pdf", content_type: "application/pdf")
      join.update!(completed: true)

      version = invoice.reload.updated_at

      patch oroshi_invoice_path(invoice), params: { oroshi_invoice: { invoice_layout: "simple" } }

      assert_not join.reload.completed?
      assert_operator invoice.reload.updated_at, :>, version
      get oroshi_invoice_path(invoice)
      assert_includes response.body, "old.pdf"
      assert_includes response.body, I18n.t("oroshi.invoices.documents.stale")
    end
  end
end
