# frozen_string_literal: true

require "application_system_test_case"
require_relative "../../support/order_sheet_world"

# Upload (the AI is stubbed) -> fix a row in the dialog -> confirm -> orders exist.
class Oroshi::OrderSheetReviewTest < ApplicationSystemTestCase
  include JavaScriptTest
  include ActiveJob::TestHelper
  include OrderSheetWorld
  include OrderSheetReadingHelpers

  setup do
    build_order_sheet_world
    use_gemini_key
    WebMock.disable_net_connect!(allow_localhost: true)
    login_as create(:user, :admin), scope: :user
  end

  def queue_adapter_for_test = ActiveJob::QueueAdapters::TestAdapter.new

  teardown { Oroshi.configuration.gemini_api_key = nil }

  # A plain gray picture.
  def png(width, height)
    chunk = ->(type, data) { [ data.bytesize ].pack("N") + type + data + [ Zlib.crc32(type + data) ].pack("N") }
    "\x89PNG\r\n\x1A\n".b + chunk.call("IHDR", [ width, height, 8, 0, 0, 0, 0 ].pack("NNC5")) +
      chunk.call("IDAT", Zlib.deflate(("\0" + ("\x80" * width)).b * height)) + chunk.call("IEND", "".b)
  end

  def upload(data, extension)
    file = Tempfile.new([ "sheet", extension ], binmode: true).tap { |f| f.write(data) && f.flush }
    visit oroshi_new_order_sheet_scan_path
    attach_file "files[]", file.path, match: :first
    assert_text I18n.t("oroshi.order_sheet_scans.upload.js.ready", count: 1)
    click_on I18n.t("oroshi.order_sheet_scans.upload.submit")
    assert_text I18n.t("oroshi.order_sheet_scans.show.reading")
    Oroshi::OrderSheetScan.last
  end

  test "a large photo is made smaller before upload and can be zoomed" do
    uploaded = upload(png(4000, 2000), ".png")
    assert_equal [ "image/jpeg", ".jpg" ], [ uploaded.file.content_type, uploaded.file.filename.extension_with_delimiter ]
    image = find(".sheet-viewer img")
    assert_equal 3500, image.evaluate_script("this.naturalWidth")
    find("button[aria-label='#{I18n.t('oroshi.order_sheet_scans.viewer.zoom_in')}']").click
    assert_equal "140%", image.evaluate_script("this.style.width")
  end

  test "upload, fix, confirm" do
    stub_reading([ written_row(section_key: "s_boxes", quantity: nil, raw_handwriting: "?", needs_review: true) ], date: "2026-07-20")
    uploaded = upload(scan.file.download, ".pdf")
    perform_enqueued_jobs
    assert uploaded.reload.ready_for_review?, uploaded.error_code
    visit oroshi_order_sheet_scan_path(uploaded)
    fill_in Oroshi::OrderSheetScan.human_attribute_name(:shipping_date), with: Date.new(2026, 7, 20)
    assert_selector "#order_sheet_plan button[type=submit]:disabled"

    # The next button opens the row; the quantity has the focus and Enter saves.
    click_on I18n.t("oroshi.order_sheet_scans.grid.next")
    assert_selector "dialog[open] input[data-sheet-autofocus]:focus"
    page.driver.browser.action.send_keys("4", :enter).perform
    assert_no_selector "dialog[open]"
    assert_selector "#sheet_cell_2_1.is-ok:focus", text: "4"
    assert_text I18n.t("oroshi.order_sheet_scans.plan.quantities", items: 40, boxes: 4, freight: 1)

    # An empty cell: quantity 1 is ready, typing replaces it.
    find("#sheet_cell_4_1").click
    assert_selector "dialog[open] input[data-sheet-autofocus]:focus"
    page.driver.browser.action.send_keys("2").perform
    within("dialog[open]") { select buyer.handle, from: Oroshi::OrderSheetScanItem.human_attribute_name(:buyer) }
    within("dialog[open]") { click_on I18n.t("oroshi.order_sheet_scan_items.form.save") }
    assert_text I18n.t("oroshi.order_sheet_scans.plan.quantities", items: 60, boxes: 6, freight: 2)

    accept_confirm { click_on I18n.t("oroshi.order_sheet_scans.plan.confirm", count: 1) }
    assert_text I18n.t("oroshi.order_sheet_scans.orders.title")
    order = Oroshi::Order.sole
    assert_equal [ 60, 6, buyer, variation ], [ order.item_quantity, order.receptacle_quantity, order.buyer, order.product_variation ]
    assert_empty page.driver.browser.logs.get(:browser).select { |entry| entry.level == "SEVERE" && entry.message.match?(/order_sheets|order-sheets/) }
  end
end
