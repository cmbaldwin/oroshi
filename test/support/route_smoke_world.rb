# frozen_string_literal: true

# Shared fixture world + route→path resolution for the route smoke and form param-shape tests.
module RouteSmokeWorld
  # Routes that cannot be smoke-tested here, with the reason.
  SKIP = {
    "oroshi/invoices#send_mail_now" => "GET with side effects: delivers the invoice email via the mail service"
  }.freeze

  # Extra query params some actions need to do real work (still fine without).
  QUERY = {
    "oroshi/orders#calendar_orders" => ->(w) { { start: (w.date - 7).iso8601, end: (w.date + 7).iso8601 } },
    "oroshi/invoices#preview" => lambda { |w|
      { start_date: w.date.to_s, end_date: w.date.to_s, supplier_organization: w.supplier_organization.id,
        invoice_format: "organization", layout: "standard" }
    },
    "oroshi/supply_dates#supply_price_actions" => ->(w) { { supply_dates: [ w.date.to_s ] } },
    "oroshi/supply_dates#supply_invoice_actions" => ->(w) { { supply_dates: [ w.date.to_s ] } },
    "oroshi/dashboard#subregions" => ->(_) { { country_id: "JP" } }
  }.freeze

  # Every Typst PDF endpoint, as [route name, extra path params, query].
  def self.pdf_endpoints
    docs = Oroshi::Documents::Dashboard::TYPES.keys.map do |type|
      [ "dashboard_document:#{type}", ->(w) { w.oroshi.orders_order_dashboard_document_path(w.date, type, format: :pdf) } ]
    end
    docs + %w[shipping_chart shipping_list shipping_slips].map do |kind|
      [ kind, ->(w) { w.oroshi.public_send("orders_order_#{kind}_path", w.date, format: :pdf) } ]
    end + [
      [ "supply_date_checklist", lambda { |w|
        w.oroshi.checklist_supply_date_path(w.date.to_s, w.subregion_id, w.reception_time.id)
      } ],
      [ "invoice_preview", lambda { |w|
        w.oroshi.w_path(start_date: w.date.to_s, end_date: w.date.to_s,
                        supplier_organization: w.supplier_organization.id, invoice_format: "organization")
      } ]
    ]
  end

  attr_reader :date, :world

  def build_world!
    @date = Time.zone.today
    @world = {}
    w = @world
    w[:supply_date] = create(:oroshi_supply_date, date: @date)
    w[:supply] = create(:oroshi_supply, supply_date: w[:supply_date])
    w[:supplier] = w[:supply].supplier
    w[:supplier_organization] = w[:supplier].supplier_organization
    w[:reception_time] = w[:supply].supply_reception_time
    w[:supply_type_variation] = w[:supply].supply_type_variation
    w[:supply_type] = w[:supply_type_variation].supply_type
    w[:order] = create(:oroshi_order, shipping_date: @date)
    w[:buyer] = w[:order].buyer
    w[:product_variation] = w[:order].product_variation
    w[:product] = w[:product_variation].product
    w[:shipping_method] = w[:order].shipping_method
    w[:shipping_organization] = w[:shipping_method].shipping_organization
    w[:shipping_receptacle] = w[:order].shipping_receptacle || create(:oroshi_shipping_receptacle)
    w[:packaging] = create(:oroshi_packaging)
    w[:material] = create(:oroshi_material)
    w[:material_category] = w[:material].material_category
    w[:production_zone] = create(:oroshi_production_zone)
    w[:product_inventory] = w[:order].product_inventory || create(:oroshi_product_inventory, product_variation: w[:product_variation])
    w[:production_request] = create(:oroshi_production_request, product_variation: w[:product_variation],
                                                                product_inventory: w[:product_inventory])
    w[:invoice] = create(:oroshi_invoice)
    w[:buyer_category] = Oroshi::BuyerCategory.create!(name: "smoke", symbol: "S", color: "#123456")
    w[:order_category] = Oroshi::OrderCategory.create!(name: "smoke", color: "#123456")
    w[:payment_receipt_adjustment_type] = Oroshi::PaymentReceiptAdjustmentType.create!(name: "smoke")
    w[:payment_receipt] = Oroshi::PaymentReceipt.create!(buyer: w[:buyer], total: 1000, deposit_total: 1000,
                                                         deposit_date: @date, deadline_date: @date, issue_date: @date)
    w[:payment_receipt_adjustment] = Oroshi::PaymentReceiptAdjustment.create!(
      payment_receipt: w[:payment_receipt], payment_receipt_adjustment_type: w[:payment_receipt_adjustment_type], amount: 10
    )
    w[:order_sheet_layout] = create(:oroshi_order_sheet_layout, buyer: w[:buyer], product_variation: w[:product_variation])
    w[:order_sheet_scan] = create(:oroshi_order_sheet_scan, :ready, layout: w[:order_sheet_layout])
    w[:order_sheet_scan_item] = create(:oroshi_order_sheet_scan_item, scan: w[:order_sheet_scan], buyer: w[:buyer],
                                                                      product_variation: w[:product_variation])
    w[:order_sheet_rule] = create(:oroshi_order_sheet_rule)
  end

  def supplier_organization = world[:supplier_organization]
  def reception_time = world[:reception_time]
  def subregion_id = supplier_organization.subregion_id || 1
  def oroshi = Oroshi::Engine.routes.url_helpers

  # :id resolves by controller; everything else by segment name.
  ID_BY_CONTROLLER = {
    "supplier_organizations" => :supplier_organization, "suppliers" => :supplier, "supply_types" => :supply_type,
    "supply_type_variations" => :supply_type_variation, "supply_reception_times" => :reception_time,
    "order_categories" => :order_category, "buyer_categories" => :buyer_category, "buyers" => :buyer,
    "supplies" => :supply, "invoices" => :invoice, "shipping_organizations" => :shipping_organization,
    "shipping_methods" => :shipping_method, "shipping_receptacles" => :shipping_receptacle,
    "packagings" => :packaging, "material_categories" => :material_category, "materials" => :material,
    "products" => :product, "product_variations" => :product_variation, "production_zones" => :production_zone,
    "orders" => :order, "product_inventories" => :product_inventory, "production_requests" => :production_request,
    "payment_receipt_adjustment_types" => :payment_receipt_adjustment_type,
    "payment_receipt_adjustments" => :payment_receipt_adjustment, "payment_receipts" => :payment_receipt,
    "order_sheet_layouts" => :order_sheet_layout, "order_sheet_scans" => :order_sheet_scan,
    "order_sheet_scan_items" => :order_sheet_scan_item, "order_sheet_rules" => :order_sheet_rule
  }.freeze

  def param_for(route, part)
    controller = route.defaults[:controller].delete_prefix("oroshi/")
    case part
    when :id
      return Oroshi::OnboardingController::ALL_STEPS.first if controller == "onboarding"

      key = ID_BY_CONTROLLER[controller] or flunk "No :id fixture for #{controller} (#{route.path.spec}); add it to ID_BY_CONTROLLER"
      world.fetch(key).id
    when :date then date.to_s
    when :subregion_ids then subregion_id
    when :supply_reception_time_ids then reception_time.id
    when :document_type then Oroshi::Documents::Dashboard::TYPES.keys.first
    when :production_view then "manufacture_date_production"
    when :item_quantity, :receptacle_quantity, :freight_quantity then 1
    when :order_id then world.fetch(:order).id
    when :slug then Oroshi::Guide.entries.find { |entry| entry.slug != "index" }&.slug || "index"
    else
      key = part.to_s.delete_suffix("_id").to_sym
      world.key?(key) or flunk "No fixture for :#{part} in #{route.path.spec}; add it to RouteSmokeWorld#build_world!"
      world.fetch(key).id
    end
  end

  def path_for(route)
    params = route.required_parts.index_with { |part| param_for(route, part) }
    path = route.format(params)
    path.empty? ? "/" : path
  end

  def self.get_routes
    Oroshi::Engine.routes.routes.select { |r| r.verb.to_s.include?("GET") && r.defaults[:controller] }
  end

  def self.route_key(route) = "#{route.defaults[:controller]}##{route.defaults[:action]}"
end
