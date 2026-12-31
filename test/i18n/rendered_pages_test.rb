# frozen_string_literal: true

require "test_helper"

# Renders the main engine screens in each locale and fails if any translation is
# missing (Rails renders those as <span class="translation_missing">).
class I18nRenderedPagesTest < ActionDispatch::IntegrationTest
  setup do
    @admin = create(:user, :admin)
    create(:onboarding_progress, :completed, user: @admin)
    sign_in @admin

    @date = Time.zone.today
    @order = create(:oroshi_order, shipping_date: @date)
    @supply_date = create(:oroshi_supply_date, date: @date)
    @scan = create(:oroshi_order_sheet_scan, :ready)
  end

  def pages
    date = @date.to_s
    {
      "home" => oroshi_root_path,
      "dashboard home" => oroshi_dashboard_home_path,
      "dashboard suppliers" => oroshi_dashboard_suppliers_organizations_path,
      "dashboard supply types" => oroshi_dashboard_supply_types_path,
      "dashboard shipping" => oroshi_dashboard_shipping_path,
      "dashboard buyers" => oroshi_dashboard_buyers_path,
      "dashboard materials" => oroshi_dashboard_materials_path,
      "dashboard products" => oroshi_dashboard_products_path,
      "dashboard stats" => oroshi_dashboard_stats_path,
      "dashboard company" => oroshi_dashboard_company_path,
      "quick look" => oroshi_quick_look_path(date: date),
      "supplies" => oroshi_supplies_path,
      "supply date" => oroshi_supply_date_path(date: date),
      "supply price actions" => supply_price_actions_oroshi_supply_dates_path(supply_dates: [ date ]),
      "supply invoice actions" => supply_invoice_actions_oroshi_supply_dates_path(supply_dates: [ date ]),
      "orders" => oroshi_orders_path(date: date),
      "orders: new entry" => oroshi_new_order_entry_path(date: date),
      "orders: orders" => oroshi_orders_orders_path(date: date),
      "orders: templates" => oroshi_orders_templates_path(date: date),
      "orders: supply usage" => oroshi_orders_supply_usage_path(date: date),
      "orders: production" => oroshi_orders_production_path(date: date),
      "orders: shipping" => oroshi_orders_shipping_path(date: date),
      "orders: sales" => oroshi_orders_sales_path(date: date),
      "orders: revenue" => oroshi_orders_revenue_path(date: date),
      "invoices" => oroshi_invoices_path,
      "payment receipts" => oroshi_payment_receipts_path,
      "order sheets" => oroshi_order_sheets_path,
      "order sheet layouts" => oroshi_order_sheet_layouts_path,
      "order sheet layout" => oroshi_order_sheet_layout_path(@scan.layout),
      "order sheet layout editor" => edit_oroshi_order_sheet_layout_path(@scan.layout),
      "order sheet scans" => oroshi_order_sheet_scans_path,
      "order sheet upload" => new_oroshi_order_sheet_scan_path,
      "order sheet review" => oroshi_order_sheet_scan_path(@scan),
      "order sheet rules" => oroshi_order_sheet_rules_path,
      "order sheet rule form" => new_oroshi_order_sheet_rule_path
    }
  end

  %i[ja en].each do |locale|
    test "main pages render without missing translations in #{locale}" do
      failures = []
      pages.each do |name, path|
        get path, params: { locale: locale }
        unless response.successful?
          failures << "#{name} (#{path}): HTTP #{response.status}"
          next
        end
        missing = response.body.scan(/translation[ _]missing[^<"]*/i).uniq
        failures << "#{name} (#{path}): #{missing.join(', ')}" if missing.any?
      end
      assert_empty failures, "Pages with problems in #{locale}:\n  #{failures.join("\n  ")}"

      get oroshi_supplies_path, params: { locale: locale }
      assert_includes response.body, I18n.t("oroshi.supplies.index.page_title", locale: locale)
    end
  end
end
