# frozen_string_literal: true

require "test_helper"

module Oroshi
  # Regressions for the supplies calendar, the price tool and supplier invoices.
  class SuppliesInvoiceFixesTest < ActionDispatch::IntegrationTest
    setup do
      @admin = create(:user, :admin)
      sign_in @admin

      @supplier_org = create(:oroshi_supplier_organization)
      @supplier = create(:oroshi_supplier, supplier_organization: @supplier_org)
      @reception_time = @supplier_org.supply_reception_times.first
      @supply_date = create(:oroshi_supply_date, date: Time.zone.today)
      @variation = @supplier.supply_type_variations.first
      @supply = create(:oroshi_supply, supply_date: @supply_date, supplier: @supplier,
                                       supply_type_variation: @variation,
                                       supply_reception_time: @reception_time,
                                       quantity: 10, price: 100)
    end

    # B4-6
    test "calendar invoice title shows the real end date and links to the edit panel" do
      invoice = create(:oroshi_invoice, start_date: Date.new(2026, 12, 1), end_date: Date.new(2026, 12, 10),
                                        supplier_organizations: [ @supplier_org ])
      get oroshi_supplies_path(format: :json, start: "2026-11-29", end: "2027-01-10")
      assert_response :success
      event = response.parsed_body.find { |e| e["type"] == "invoice" && e["id"] == invoice.id }
      assert_includes event["title"], "2026年12月10日"
      assert_not_includes event["title"], "2026年12月09日"
      assert_equal edit_oroshi_invoice_path(invoice), event["editUrl"]
    end

    test "calendar receives its URLs from route helpers" do
      get oroshi_supplies_path
      assert_response :success
      assert_select "[data-oroshi--supplies--calendar-events-url-value='#{oroshi_supplies_path(format: :json)}']"
      assert_select "[data-oroshi--supplies--calendar-supply-price-actions-url-value='#{supply_price_actions_oroshi_supply_dates_path}']"
    end

    # B4-7
    test "invoice form preselects the saved layout" do
      invoice = create(:oroshi_invoice, invoice_layout: "standard", sent_at: nil, supplier_organizations: [ @supplier_org ])
      get oroshi_invoice_path(invoice)
      assert_response :success
      assert_select "select[name$='[invoice_layout]'] option[selected][value='standard']"
      assert_select "label[for$='_send_email']"
    end

    test "the chosen paper size is saved with the invoice and preselected" do
      invoice = create(:oroshi_invoice, sent_at: nil, supplier_organizations: [ @supplier_org ])
      patch oroshi_invoice_path(invoice), params: { paper: "b4", invoice: { invoice_layout: "standard" } }
      assert_equal "b4", invoice.reload.paper

      get oroshi_invoice_path(invoice)
      assert_select "select[name='paper'] option[selected][value='b4']"
    end

    # B4-8
    test "price tool skips locked supplies and reports how many" do
      @supply.update_columns(locked: true)
      post set_supply_prices_oroshi_supply_dates_path(supply_dates: [ @supply_date.date ]),
           params: { prices: { @supplier_org.id.to_s => { "0" => {
             supplier_ids: [ "", @supplier.id.to_s ], basket_prices: { @variation.id.to_s => "1200" }
           } } } }, as: :turbo_stream
      assert_response :ok
      assert_equal 100, @supply.reload.price.to_i
      assert_includes response.body, I18n.t("oroshi.master_data.skipped_locked_supplies", count: 1)
    end

    # B4-12
    test "price tool lists only organizations with supply in the range" do
      other_org = create(:oroshi_supplier_organization)
      get supply_price_actions_oroshi_supply_dates_path(supply_dates: [ @supply_date.date ]), as: :turbo_stream
      assert_response :ok
      assert_includes response.body, %(prices[#{@supplier_org.id}])
      assert_not_includes response.body, %(prices[#{other_org.id}])
    end

    # B4-3
    test "employees get read-only supply inputs" do
      sign_out @admin
      sign_in create(:user, :employee)
      post entry_oroshi_supply_date_path(@supply_date.date, @supplier_org.id, @reception_time.id), as: :turbo_stream
      assert_response :success
      html = Nokogiri::HTML(response.body)
      quantity_inputs = html.css("input.quantity")
      assert quantity_inputs.any?
      assert(quantity_inputs.all? { |input| input["disabled"] })
    end

    test "employees get a read-only saved supply" do
      sign_out @admin
      sign_in create(:user, :employee)
      get oroshi_supply_path(@supply)
      assert_response :success
      assert Nokogiri::HTML(response.body).css("input#supply_quantity_#{@supply.id}[disabled]").any?
    end

    test "admins get editable supply inputs" do
      get oroshi_supply_path(@supply)
      assert Nokogiri::HTML(response.body).css("input#supply_quantity_#{@supply.id}:not([disabled])").any?

      # A saved supply loads later in its own frame; without one the form holds an empty field.
      @supply.destroy!
      post entry_oroshi_supply_date_path(@supply_date.date, @supplier_org.id, @reception_time.id), as: :turbo_stream
      assert_response :success
      assert Nokogiri::HTML(response.body).css("input.quantity:not([disabled])").any?
    end
  end
end
