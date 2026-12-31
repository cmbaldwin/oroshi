# frozen_string_literal: true

require "test_helper"
require_relative "../../support/order_sheet_world"

# Upload, file serving, review page, plan and confirm. Roles are covered by order_sheets_access_test.
class Oroshi::OrderSheetScansTest < ActionDispatch::IntegrationTest
  include ActiveJob::TestHelper
  include OrderSheetWorld
  include OrderSheetReadingHelpers

  setup do
    build_order_sheet_world
    use_gemini_key
    sign_in create(:user, :admin)
  end

  def queue_adapter_for_test = ActiveJob::QueueAdapters::TestAdapter.new

  teardown { Oroshi.configuration.gemini_api_key = nil }

  def upload(name = "sheet.pdf", data: scan.file.download, type: "application/pdf")
    Rack::Test::UploadedFile.new(StringIO.new(data), type, original_filename: name)
  end

  def t(key, **) = I18n.t("oroshi.order_sheet_scans.#{key}", **)
  def error(code) = I18n.t("oroshi.order_sheets.errors.#{code}")
  def digest = css_select("input[name=digest]").first["value"]

  # --- Upload ---------------------------------------------------------------------

  test "one file becomes one scan, queued for reading" do
    layout = scan.layout
    layout.update_column(:grid, layout.grid.deep_merge("cells" => { "1:2" => { "skip" => true } }))
    assert_enqueued_jobs 1, only: Oroshi::OrderSheetExtractJob do
      post oroshi_order_sheet_scans_path, params: { files: [ "", upload ] }
    end
    created = Oroshi::OrderSheetScan.last
    assert_redirected_to oroshi_order_sheet_scan_path(created)
    assert_equal [ layout, "pending", [ "s_items" ] ], [ created.layout, created.status, created.excluded_sections ]
    assert created.uploaded_by
    follow_redirect!
    assert_select "turbo-cable-stream-source"
    assert_select "#order_sheet_grid", 0
  end

  test "good files are kept when others are refused" do
    assert_enqueued_jobs 2, only: Oroshi::OrderSheetExtractJob do
      post oroshi_order_sheet_scans_path, params: { files: [ upload("a.pdf"), upload("偽物.pdf", data: "<html>"), upload("b.pdf") ] }
    end
    assert_redirected_to oroshi_order_sheet_scans_path
    assert_equal "偽物.pdf: #{error(:unsupported_type)}", flash[:alert]
    assert_equal t("create.started", count: 2), flash[:notice]
  end

  test "nothing is saved without files, a key or a layout, or with too many files" do
    too_many = Array.new(Oroshi::OrderSheets::UploadCheck::MAX_FILES + 1) { upload }
    assert_no_difference -> { Oroshi::OrderSheetScan.count } do
      { t("create.no_files") => {}, error(:too_many_files) => { files: too_many } }.each do |message, params|
        post oroshi_order_sheet_scans_path, params: params
        assert_redirected_to oroshi_new_order_sheet_scan_path
        assert_equal message, flash[:alert]
      end
      scan.layout.update_column(:active, false)
      post oroshi_order_sheet_scans_path, params: { files: [ upload ] }
      assert_equal error(:no_layout), flash[:alert]
      Oroshi.configuration.stubs(:order_sheet_scanning?).returns(false)
      post oroshi_order_sheet_scans_path, params: { files: [ upload ] }
      assert_equal error(:not_configured), flash[:alert]
    end
  end

  # --- File -------------------------------------------------------------------------

  test "the file is served inline, never cached, to staff only" do
    get file_oroshi_order_sheet_scan_path(scan)
    assert_response :success
    assert_equal "application/pdf", response.media_type
    assert_match(/\Ainline/, response.headers["Content-Disposition"])
    assert_equal "nosniff", response.headers["X-Content-Type-Options"]
    assert_equal %w[no-store private], response.headers["Cache-Control"].split(", ").sort
    assert_equal scan.file.download, response.body

    { employee: 200, supplier: 303, user: 303 }.each do |role, status|
      sign_in create(:user, role: role)
      get file_oroshi_order_sheet_scan_path(scan)
      assert_equal status, response.status, role
    end
    sign_out :user
    get file_oroshi_order_sheet_scan_path(scan)
    assert_redirected_to new_user_session_path
  end

  test "a stored type outside the list or a lost file is not served" do
    scan.file.blob.update_column(:content_type, "text/html")
    get file_oroshi_order_sheet_scan_path(scan)
    assert_response :not_found
    scan.file.blob.update_column(:content_type, "application/pdf")
    scan.file.blob.service.delete(scan.file.key)
    get file_oroshi_order_sheet_scan_path(scan)
    assert_response :not_found
  end

  # --- List and review page -------------------------------------------------------------

  test "the list has a tab per state and counts rows to check" do
    row(1, needs_review: true)
    failed = create(:oroshi_order_sheet_scan, :failed, layout: scan.layout)
    archived = create(:oroshi_order_sheet_scan, :confirmed, layout: scan.layout, archived_at: Time.current)
    { nil => scan, "review" => scan, "failed" => failed, "archived" => archived, "nonsense" => scan }.each do |tab, expected|
      get oroshi_order_sheet_scans_path(tab: tab)
      assert_select ".order-sheets-scan", 1
      assert_select ".order-sheets-scan[href=?]", oroshi_order_sheet_scan_path(expected)
    end
    get oroshi_order_sheet_scans_path
    assert_select ".order-sheets-scan", text: /#{t('index.flagged', count: 1)}/
  end

  test "the review page shows written text escaped, every state and the plan" do
    row(3, raw_handwriting: "3")
    row(nil, cell: "3:1", buyer: nil, buyer_label: "<script>x</script>")
    row(2, cell: nil, section_key: nil, needs_review: true)
    get oroshi_order_sheet_scan_path(scan)
    assert_response :success
    assert_no_match "<script>x", response.body
    assert_select "#sheet_cell_2_1.is-ok"
    assert_select "#sheet_cell_3_1.is-blocker"
    assert_select "#sheet_cell_4_1.is-empty"
    assert_select ".sheet-not-placed .sheet-open.is-check", 1
    assert_select "turbo-frame#order_sheet_plan button[type=submit][disabled]"
  end

  test "an employee sees the page without any way to change it" do
    row
    past_order(shipping_date: date, status: :shipped)
    sign_in create(:user, :employee)
    get oroshi_order_sheet_scan_path(scan)
    assert_response :success
    assert_select "dialog, .sheet-review a[data-turbo-frame=order_sheet_dialog], #order_sheet_plan button", 0
    assert_select "#order_sheet_plan select[disabled]", 1
  end

  test "date and sections are saved, and a section taken back revives its rows" do
    scan.update!(excluded_sections: %w[s_items])
    item = row(1, section_key: "s_items", cell: "2:2", skip: true)
    patch oroshi_order_sheet_scan_path(scan), params: { order_sheet_scan: { shipping_date: "2026-08-01", excluded_sections: [ "", "s_boxes", "invented" ] } }
    assert_redirected_to oroshi_order_sheet_scan_path(scan)
    assert_equal [ Date.new(2026, 8, 1), "manual", %w[s_boxes] ], [ scan.reload.shipping_date, scan.date_source, scan.excluded_sections ]
    assert_not item.reload.skip
  end

  test "an unchanged date keeps its source" do
    patch oroshi_order_sheet_scan_path(scan), params: { order_sheet_scan: { shipping_date: date.iso8601, excluded_sections: [ "" ] } }
    assert_equal "sheet", scan.reload.date_source
  end

  test "confirmed and archived sheets cannot be changed" do
    [ { status: "confirmed" }, { status: "ready_for_review", archived_at: Time.current } ].each do |state|
      scan.update!(state)
      patch oroshi_order_sheet_scan_path(scan), params: { order_sheet_scan: { shipping_date: "2026-08-01" } }
      assert_equal I18n.t("oroshi.order_sheets.review.closed"), flash[:alert]
      assert_equal date, scan.reload.shipping_date
      get oroshi_order_sheet_scan_path(scan)
      assert_response :success
      assert_select "dialog", 0
    end
  end

  test "archive, restore and delete" do
    order = past_order(shipping_date: date)
    row(1, order: order)
    post archive_oroshi_order_sheet_scan_path(scan)
    assert scan.reload.archived?
    post unarchive_oroshi_order_sheet_scan_path(scan)
    assert_not scan.reload.archived?
    blob = scan.file.blob
    perform_enqueued_jobs(only: ActiveStorage::PurgeJob) { delete oroshi_order_sheet_scan_path(scan) }
    assert_not Oroshi::OrderSheetScan.exists?(scan.id)
    assert_not ActiveStorage::Blob.exists?(blob.id)
    assert Oroshi::Order.exists?(order.id)
  end

  # --- Read again -------------------------------------------------------------------------

  test "reading again can use another layout, which is then fixed" do
    other = create(:oroshi_order_sheet_layout, grid: grid)
    assert_enqueued_jobs 1, only: Oroshi::OrderSheetExtractJob do
      post extract_oroshi_order_sheet_scan_path(scan), params: { layout_id: other.id }
    end
    assert_equal [ other, true, "pending" ], [ scan.reload.layout, scan.layout_pinned, scan.status ]
  end

  test "a confirmed, archived or already waiting sheet is not read again" do
    [ { status: "confirmed" }, { status: "failed", archived_at: Time.current }, { status: "processing", archived_at: nil, extraction_started_at: Time.current } ].each do |state|
      scan.update!(state)
      assert_no_enqueued_jobs(only: Oroshi::OrderSheetExtractJob) { post extract_oroshi_order_sheet_scan_path(scan) }
      assert_equal t("extract.not_started"), flash[:alert]
    end
  end

  # --- Plan and confirm ----------------------------------------------------------------------

  test "choosing in the plan, then confirming, makes the orders and shows them" do
    past_order(shipping_date: date)
    row(6)
    key = line.key
    get plan_oroshi_order_sheet_scan_path(scan), params: { choices: { key => "add" } }
    assert_select "select[name=?] option[selected][value=add]", "choices[#{key}]"
    assert_difference -> { Oroshi::Order.count }, 1 do
      post confirm_oroshi_order_sheet_scan_path(scan), params: { digest: digest, choices: { key => "add" } }
    end
    assert_redirected_to oroshi_order_sheet_scan_path(scan)
    follow_redirect!
    assert_select "a[href=?]", oroshi_orders_path(date)
    assert_select "button", text: t("show.read_again"), count: 0
    get plan_oroshi_order_sheet_scan_path(scan)
    assert_redirected_to oroshi_order_sheet_scan_path(scan)
  end

  test "a stale plan saves nothing and is shown again with the choices kept" do
    past_order(shipping_date: date)
    item = row(6)
    key = line.key
    get oroshi_order_sheet_scan_path(scan)
    shown = digest
    item.update!(quantity: 7)
    assert_no_difference -> { Oroshi::Order.count } do
      post confirm_oroshi_order_sheet_scan_path(scan), params: { digest: shown, choices: { key => "add" } }
    end
    assert_response :unprocessable_entity
    assert_select ".alert-danger", text: /#{t('confirm.plan_changed')}/
    assert_select "select[name=?] option[selected][value=add]", "choices[#{key}]"
    assert scan.reload.ready_for_review?
  end

  test "confirming twice, or with blockers, is refused" do
    row(nil)
    get oroshi_order_sheet_scan_path(scan)
    post confirm_oroshi_order_sheet_scan_path(scan), params: { digest: digest }
    assert_equal t("confirm.not_ready"), flash[:alert]

    scan.items.first.update!(quantity: 1)
    get oroshi_order_sheet_scan_path(scan)
    shown = digest
    assert_difference -> { Oroshi::Order.count }, 1 do
      2.times { post confirm_oroshi_order_sheet_scan_path(scan), params: { digest: shown } }
    end
    assert_equal t("confirm.already_confirmed"), flash[:alert]
  end
end
