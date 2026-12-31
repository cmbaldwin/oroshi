# frozen_string_literal: true

require "test_helper"
require_relative "../../support/route_smoke_world"

# The role table for order sheets, checked on every order sheet route, so an action
# added later is covered (and closed to read-only roles) without editing this file.
class Oroshi::OrderSheetsAccessTest < ActionDispatch::IntegrationTest
  include RouteSmokeWorld

  ROUTES = Oroshi::Engine.routes.routes.select { |r| r.defaults[:controller].to_s.start_with?("oroshi/order_sheet") }

  setup do
    @admin = create(:user, :admin)
    build_world!
  end

  teardown { Oroshi.configuration.order_sheet_scanning = true }

  def denial_messages
    %i[denied read_only awaiting_approval demo_account rate_limited scanning_off].map { |k| I18n.t("oroshi.authorization.#{k}") }
  end

  def denied?
    response.status == 403 || (response.status == 303 && flash[:alert].in?(denial_messages))
  end

  # Rolled back, so one route's write cannot affect the next.
  def request_route(route)
    ActiveRecord::Base.transaction(requires_new: true) do
      process route.verb.downcase.to_sym, "/oroshi#{path_for(route)}"
      raise ActiveRecord::Rollback
    end
  end

  def employee_reads?(route)
    route.verb == "GET" && !route.defaults[:action].in?(%w[new edit])
  end

  test "every order sheet controller is a staff area with the shared access rules" do
    assert_operator ROUTES.size, :>=, 35
    ROUTES.map { |r| r.defaults[:controller] }.uniq.each do |path|
      assert_includes Oroshi::ApplicationController::STAFF_AREAS, path.delete_prefix("oroshi/")
      assert_includes "#{path}_controller".camelize.constantize.ancestors, Oroshi::OrderSheetAccess
    end
  end

  { admin: :all, vip: :all, employee: :reads, supplier: :none, user: :none }.each do |role, access|
    test "#{role} may use #{access} of the order sheet routes" do
      user = create(:user, role: role)
      sign_in user
      wrong = ROUTES.filter_map do |route|
        request_route(route)
        allowed = access == :all || (access == :reads && employee_reads?(route))
        "#{route.verb} #{route.path.spec}: #{response.status}" if denied? == allowed
      end
      assert_empty wrong, "#{role} (#{access}) got the wrong answer:\n  #{wrong.join("\n  ")}"
    end
  end

  test "an unapproved employee and a signed-out visitor get nothing" do
    ROUTES.each do |route|
      request_route(route)
      assert_redirected_to new_user_session_path, "#{route.verb} #{route.path.spec}"
    end
    sign_in create(:user, :employee, :unapproved)
    ROUTES.each do |route|
      request_route(route)
      assert denied?, "#{route.verb} #{route.path.spec}"
    end
  end

  # --- Actions that send a sheet to the AI ----------------------------------------

  def ai_requests
    [ -> { post oroshi_order_sheet_scans_path },
      -> { post extract_oroshi_order_sheet_scan_path(world[:order_sheet_scan]) } ]
  end

  def assert_ai_denied(reason)
    ai_requests.each do |request|
      sign_in @admin
      instance_exec(&request)
      assert_response :see_other
      assert_equal I18n.t("oroshi.authorization.#{reason}"), flash[:alert]
    end
  end

  test "scanning switched off refuses upload and reading" do
    Oroshi.configuration.order_sheet_scanning = false
    assert_ai_denied :scanning_off
  end

  test "demo accounts cannot upload or read" do
    User.class_eval { def demo_account? = true }
    assert_ai_denied :demo_account
  ensure
    User.class_eval { remove_method :demo_account? }
  end

  test "upload and reading share one hourly budget per user" do
    keys = []
    ActiveSupport::Cache::NullStore.any_instance.stubs(:increment).with { |key, *| keys << key }
                                   .returns(Oroshi::OrderSheetAccess::AI_REQUESTS_PER_HOUR + 1)
    assert_ai_denied :rate_limited
    assert_equal [ "rate-limit:oroshi/order_sheets:#{@admin.id}" ], keys.uniq
  end

  # --- Hub -----------------------------------------------------------------------

  test "hub counts, lists scans and links to the active layout" do
    world[:order_sheet_layout].update!(active: true)
    create(:oroshi_order_sheet_scan, :failed)
    create(:oroshi_order_sheet_scan, :failed, archived_at: Time.current)
    sign_in @admin
    get oroshi_order_sheets_path
    assert_response :success
    assert_equal %w[1 1], css_select(".kpi-value").first(2).map { |node| node.text.strip }
    assert_select ".order-sheets-scan", 2
    assert_select "a[href=?]", print_oroshi_order_sheet_layout_path(world[:order_sheet_layout])
    assert_select "a[href=?]", new_oroshi_order_sheet_scan_path
  end

  test "hub hides uploading from employees" do
    sign_in create(:user, :employee)
    get oroshi_order_sheets_path
    assert_response :success
    assert_select "a[href=?]", new_oroshi_order_sheet_scan_path, count: 0
  end
end
