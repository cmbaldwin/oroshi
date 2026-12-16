# frozen_string_literal: true

require "test_helper"

# The role matrix in Oroshi::ApplicationController, request by request.
class Oroshi::AuthorizationTest < ActionDispatch::IntegrationTest
  setup do
    @admin = create(:user, :admin)
    @vip = create(:user, :vip)
    @employee = create(:user, :employee)
    @supplier_user = create(:user, :supplier)
    @user = create(:user, role: :user)
    @unapproved = create(:user, role: :user, approved: false)

    @supplier_org = create(:oroshi_supplier_organization)
    @supplier = create(:oroshi_supplier, supplier_organization: @supplier_org, user: @supplier_user)
    @other_supplier = create(:oroshi_supplier, supplier_organization: @supplier_org)
    @own_supply = create(:oroshi_supply, supplier: @supplier, quantity: 1)
    @other_supply = create(:oroshi_supply, supplier: @other_supplier, quantity: 1)
  end

  def denied_message = I18n.t("oroshi.authorization.denied")
  def read_only_message = I18n.t("oroshi.authorization.read_only")

  def assert_denied(message = nil)
    assert_includes [ 303, 403 ], response.status, "expected a denial, got #{response.status}"
    assert_equal(message, flash[:alert]) if message && response.status == 303
  end

  def assert_allowed
    assert_not_includes [ 403 ], response.status
    assert_not_includes [ denied_message, read_only_message, I18n.t("oroshi.authorization.awaiting_approval") ],
                        flash[:alert], "request was denied: #{flash[:alert]}"
  end

  # --- Representative writes ---------------------------------------------------

  WRITES = {
    settings_create: -> { post oroshi_production_zones_path, params: { production_zone: { name: "Z" } } },
    company_settings: -> { post oroshi_dashboard_company_settings_path, params: { company_settings: { name: "X" } } },
    order_create: -> { post oroshi_orders_path, params: { order: { item_quantity: 1 } } },
    payment_receipt_create: -> { post oroshi_payment_receipts_path, params: { payment_receipt: { total: 1 } } },
    invoice_create: -> { post oroshi_invoices_path, params: { invoice: { start_date: "2026-01-01" } } },
    product_inventory_create: -> { post oroshi_product_inventories_path, params: { product_inventory: { quantity: 1 } } }
  }.freeze

  WRITES.each do |name, request|
    %i[admin vip].each do |role|
      test "#{role} may #{name}" do
        sign_in instance_variable_get(:"@#{role}")
        instance_exec(&request)
        assert_allowed
      end
    end

    %i[employee supplier_user user].each do |role|
      test "#{role} may not #{name}" do
        sign_in instance_variable_get(:"@#{role}")
        instance_exec(&request)
        assert_denied
        assert_equal oroshi_root_path, URI(response.location).path if response.status == 303
      end
    end

    test "signed-out visitor may not #{name}" do
      instance_exec(&request)
      assert_redirected_to new_user_session_path
    end
  end

  test "admin settings write is saved; employee one is not" do
    sign_in @admin
    assert_difference -> { Oroshi::ProductionZone.count }, 1 do
      post oroshi_production_zones_path, params: { production_zone: { name: "Admin zone" } }
    end
    sign_in @employee
    assert_no_difference -> { Oroshi::ProductionZone.count } do
      post oroshi_production_zones_path, params: { production_zone: { name: "Employee zone" } }
    end
    assert_denied read_only_message
  end

  # --- Reads -------------------------------------------------------------------

  test "employee reads staff pages" do
    sign_in @employee
    [ oroshi_dashboard_home_path, oroshi_payment_receipts_path, oroshi_invoices_path,
      oroshi_supplies_path, oroshi_orders_path ].each do |path|
      get path
      assert_allowed
    end
  end

  test "user reads the dashboard and help but not orders, payments, invoices or supplies" do
    sign_in @user
    get oroshi_root_path
    assert_response :success
    get oroshi_help_path
    assert_response :success
    [ oroshi_orders_path, oroshi_payment_receipts_path, oroshi_invoices_path,
      oroshi_supplies_path, oroshi_quick_look_path ].each do |path|
      get path
      assert_denied denied_message
    end
  end

  test "supplier lands on the supply calendar and stays out of staff areas" do
    sign_in @supplier_user
    get oroshi_root_path
    assert_redirected_to oroshi_supplies_path
    get oroshi_supplies_path
    assert_response :success
    [ oroshi_dashboard_home_path, oroshi_orders_path, oroshi_payment_receipts_path,
      oroshi_invoices_path, oroshi_production_zones_path ].each do |path|
      get path
      assert_denied denied_message
    end
  end

  test "supply entry page is readable by a supplier" do
    sign_in @supplier_user
    reception_time = @own_supply.supply_reception_time
    post oroshi_entry_supply_date_path(@own_supply.supply_date.date, @supplier_org.id, reception_time.id)
    assert_allowed
  end

  # --- Supplies: own vs other supplier ----------------------------------------

  test "supplier updates their own supply but not another supplier's" do
    sign_in @supplier_user
    patch oroshi_supply_path(@own_supply), params: { supply: { quantity: 7 } }
    assert_response :ok
    assert_equal 7, @own_supply.reload.quantity.to_i

    patch oroshi_supply_path(@other_supply), params: { supply: { quantity: 7 } }
    assert_denied
    assert_equal 1, @other_supply.reload.quantity.to_i
  end

  test "supplier cannot move their supply to another supplier" do
    sign_in @supplier_user
    patch oroshi_supply_path(@own_supply), params: { supply: { supplier_id: @other_supplier.id } }
    assert_denied
    assert_equal @supplier.id, @own_supply.reload.supplier_id
  end

  test "supplier creates supply only for their own supplier" do
    sign_in @supplier_user
    attrs = @own_supply.attributes.slice("supply_date_id", "supply_type_variation_id", "supply_reception_time_id")
    assert_no_difference -> { Oroshi::Supply.count } do
      post oroshi_supplies_path, params: { supply: attrs.merge(supplier_id: @other_supplier.id, quantity: 2, entry_index: 5) }
    end
    assert_denied
    get oroshi_supplies_path # a full 200 page sweeps the denial flash
    post oroshi_supplies_path, params: { supply: attrs.merge(supplier_id: @supplier.id, quantity: 2, entry_index: 5) }
    assert_allowed
  end

  test "employee cannot update supplies; admin and vip can" do
    sign_in @employee
    patch oroshi_supply_path(@other_supply), params: { supply: { quantity: 9 } }
    assert_denied
    [ @admin, @vip ].each do |user|
      sign_in user
      patch oroshi_supply_path(@other_supply), params: { supply: { quantity: 9 } }
      assert_response :ok
    end
    assert_equal 9, @other_supply.reload.quantity.to_i
  end

  # --- How a denial answers ----------------------------------------------------

  test "HTML denial redirects back to the referring page with a flash" do
    sign_in @employee
    # A full page, so the followed redirect renders the layout and its flash region.
    post oroshi_production_zones_path, params: { production_zone: { name: "Z" } },
                                       headers: { "HTTP_REFERER" => "http://www.example.com/oroshi" }
    assert_response :see_other
    assert_redirected_to "/oroshi"
    assert_equal read_only_message, flash[:alert]
    follow_redirect!
    assert_select "#notifications .alert-danger", text: read_only_message
  end

  test "Turbo Stream denial is a 403 stream with the message" do
    sign_in @employee
    post oroshi_production_zones_path, params: { production_zone: { name: "Z" } }, as: :turbo_stream
    assert_response :forbidden
    assert_equal "text/vnd.turbo-stream.html", response.media_type
    assert_includes response.body, read_only_message
  end

  test "JSON denial is a 403 with the message" do
    sign_in @supplier_user
    patch oroshi_supply_path(@other_supply), params: { supply: { quantity: 3 } }, as: :json
    assert_response :forbidden
    assert_equal denied_message, response.parsed_body["error"]
  end

  test "Turbo Frame denial renders the message inside the frame" do
    sign_in @supplier_user
    get oroshi_dashboard_home_path, headers: { "Turbo-Frame" => "dashboard_frame" }
    assert_response :forbidden
    assert_select "turbo-frame#dashboard_frame", text: denied_message
  end

  # --- Approval ----------------------------------------------------------------

  test "unapproved user is sent to the help center, without a redirect loop" do
    sign_in @unapproved
    get oroshi_dashboard_home_path
    assert_redirected_to oroshi_help_path
    assert_equal I18n.t("oroshi.authorization.awaiting_approval"), flash[:alert]
    follow_redirect!
    assert_response :success
    assert_select "#notifications .alert-danger", text: I18n.t("oroshi.authorization.awaiting_approval")
  end

  test "unapproved user hitting the root ends on the help center" do
    sign_in @unapproved
    get oroshi_root_path
    3.times { follow_redirect! if response.redirect? }
    assert_response :success
    assert_equal oroshi_help_path, path
  end

  test "flash is shown to signed-out visitors" do
    get oroshi_root_path
    follow_redirect!
    assert_select "#notifications .alert-danger"
  end

  test "employee cannot invoke state-changing GET endpoints (send_mail_now, production convert)" do
    invoice = create(:oroshi_invoice)
    sign_in @employee

    get send_mail_now_oroshi_invoice_path(invoice)
    assert_denied read_only_message

    get convert_oroshi_production_requests_path(Time.zone.today)
    assert_denied read_only_message
  end

  test "employee can view supplier rows in settings" do
    sign_in @employee
    get edit_oroshi_supplier_path(@supplier)
    assert_response :success
  end

  test "supplier cannot set supply price, edit a locked supply, or reassign their supplier record" do
    sign_in @supplier_user

    patch oroshi_supply_path(@own_supply), params: { supply: { quantity: 5, price: 9999 } }
    assert_response :ok
    assert_equal 5, @own_supply.reload.quantity.to_i
    assert_not_equal 9999, @own_supply.price.to_i

    @own_supply.update_column(:locked, true)
    patch oroshi_supply_path(@own_supply), params: { supply: { quantity: 10 } }
    assert_denied
    assert_equal 5, @own_supply.reload.quantity.to_i

    other_org = create(:oroshi_supplier_organization)
    patch oroshi_supplier_path(@supplier),
          params: { supplier: { user_id: @admin.id, supplier_organization_id: other_org.id } }
    assert_equal @supplier_user.id, @supplier.reload.user_id
    assert_equal @supplier_org.id, @supplier.supplier_organization_id
  end

  test "denial_location safely ignores external or non-HTTP referers without 500" do
    sign_in @employee
    [ "https://evil.example//evil.example/phish", "about:blank", "/relative/path" ].each do |referer|
      post oroshi_production_zones_path, params: { production_zone: { name: "Z" } },
                                         headers: { "HTTP_REFERER" => referer }
      assert_response :see_other
      assert_redirected_to oroshi_root_path
    end
  end
end
