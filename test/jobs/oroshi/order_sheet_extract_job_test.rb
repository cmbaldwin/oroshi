# frozen_string_literal: true

require "test_helper"
require_relative "../../support/order_sheet_reading_helpers"

class Oroshi::OrderSheetExtractJobTest < ActiveJob::TestCase
  include OrderSheetReadingHelpers

  # The test environment otherwise runs jobs inline.
  def queue_adapter_for_test = ActiveJob::QueueAdapters::TestAdapter.new

  setup do
    use_gemini_key
    @buyer = create(:oroshi_buyer, handle: "卸先A")
    @variation = create(:oroshi_product_variation)
    @layout = create(:oroshi_order_sheet_layout, :active, buyer: @buyer, product_variation: @variation, version: "v1")
    @scan = create(:oroshi_order_sheet_scan, layout: nil)
  end

  teardown { Oroshi.reset_configuration! }

  def read!
    assert @scan.request_extraction!
    perform_enqueued_jobs
    @scan.reload
  end

  test "saves matched rows, an immutable reading, the date and usage" do
    day = Time.zone.today + 1
    stub_reading([ written_row(bundled: true) ], date_iso: day.iso8601, sheet_stamp: "OROSHI-SHEET:v1")
    read!

    assert_equal [ "ready_for_review", @layout, day, "sheet" ],
                 [ @scan.status, @scan.layout, @scan.shipping_date, @scan.date_source ]
    item = @scan.items.sole
    assert_equal [ @buyer, @variation, "2:1", "s_test1", 3, true, false, "r1" ],
                 [ item.buyer, item.product_variation, item.cell, item.section_key, item.quantity, item.bundled,
                   item.needs_review, item.reading_uid ]
    reading = @scan.readings.sole
    assert_equal [ "gemini-flash-latest", "r1", @buyer.id ], [ reading.model, *reading.rows[0].values_at("uid", "buyer_id") ]
    assert_equal({ "totalTokenCount" => 12 }, @scan.meta["usage"])
    assert_equal day.iso8601, @scan.raw_extraction["date_iso"]
  end

  test "the prompt has the grid and extraction notes but no ids, and ignores excluded sections" do
    create(:oroshi_order_sheet_rule, instruction: "三角は同梱")
    stub_reading
    read!
    assert_requested(:post, MODEL_URL) do |request|
      prompt = JSON.parse(request.body).dig("contents", 0, "parts", 0, "text")
      prompt.include?('"cell":"2:1"') && prompt.include?("三角は同梱") && !prompt.include?("buyer_id")
    end

    @scan.update!(excluded_sections: [ "s_test1" ])
    read!
    assert @scan.items.sole.skip
    assert_requested(:post, MODEL_URL) { |r| r.body.include?("Ignore these sections") }
  end

  test "caps oversized and invented output" do
    wild = written_row(cell: "99:9", section_key: "nope", buyer_label: "あ" * 500, quantity: 1_000_000,
                       pack_size: 2.5, confidence: 7, raw_handwriting: { "x" => 1 }, buyer_id: 1, order_id: 1)
    stub_reading([ "junk", *Array.new(600) { wild } ])
    read!

    assert_equal 500, @scan.items.size
    item = @scan.items.first
    assert_equal [ nil, nil, 200, nil, nil, nil, nil, true ],
                 [ item.cell, item.section_key, item.buyer_label.length, item.quantity, item.pack_size,
                   item.confidence, item.raw_handwriting, item.needs_review ]
    assert_nil item.order_id
  end

  test "reading again replaces rows, keeps a typed date and adds a reading" do
    typed = Time.zone.today - 3
    @scan.update!(shipping_date: typed, date_source: "manual")
    stub_reading([ written_row, written_row ], date_iso: Time.zone.today.iso8601)
    read!
    stub_reading([ written_row(quantity: 5) ])
    read!

    assert_equal [ 5 ], @scan.items.map(&:quantity)
    assert_equal [ 2, typed ], [ @scan.readings.count, @scan.shipping_date ]
  end

  test "date from the file name when none is written, ignoring far-off dates" do
    day = Time.zone.today
    @scan.file.blob.update!(filename: "scan_#{day.strftime("%Y%m%d")}.pdf")
    stub_reading([ written_row ], date_iso: "2001-01-01")
    read!
    assert_equal [ day, "filename" ], [ @scan.shipping_date, @scan.date_source ]
  end

  test "a job with an old token does nothing, and a late reply is dropped" do
    assert @scan.request_extraction!
    Oroshi::OrderSheetExtractJob.perform_now(@scan.id, "old")
    assert_equal "pending", @scan.reload.status
    assert_not_requested :post, MODEL_URL

    stub_request(:post, MODEL_URL).to_return do
      @scan.update_columns(extraction_token: "newer")
      { status: 200, body: reply_body([ written_row ]) }
    end
    perform_enqueued_jobs
    assert_equal [ "processing", 0, 0 ], [ @scan.reload.status, @scan.items.count, @scan.readings.count ]
  end

  test "switches to the stamped layout and reads once more, unless pinned or unknown" do
    other = create(:oroshi_order_sheet_layout, buyer: @buyer, product_variation: @variation, version: "v2")
    stub_reading([ written_row ], sheet_stamp: "OROSHI-SHEET:v2")
    read!
    assert_equal other, @scan.layout
    assert_requested :post, MODEL_URL, times: 2

    WebMock.reset!
    @scan.update!(layout: @layout, layout_pinned: true)
    stub_reading([ written_row ], sheet_stamp: "OROSHI-SHEET:v2")
    read!
    assert_equal @layout, @scan.layout
    assert_requested :post, MODEL_URL, times: 1

    stub_reading([ written_row ], sheet_stamp: "OROSHI-SHEET:v9")
    read!
    assert_equal [ @layout, true ], [ @scan.layout, @scan.meta["stamp_unknown"] ]
  end

  test "passing errors are tried three times, then the scan fails with the code" do
    stub_request(:post, MODEL_URL).to_raise(Net::ReadTimeout)
    assert @scan.request_extraction!
    3.times { perform_enqueued_jobs }

    assert_no_enqueued_jobs
    assert_requested :post, MODEL_URL, times: 3
    assert_equal [ "failed", "timeout" ], [ @scan.reload.status, @scan.error_code ]
    assert @scan.file.attached?
  end

  test "a retry can succeed" do
    stub_request(:post, MODEL_URL).to_return({ status: 503 }, { status: 200, body: reply_body([ written_row ]) })
    assert @scan.request_extraction!
    2.times { perform_enqueued_jobs }
    assert_equal [ "ready_for_review", nil ], [ @scan.reload.status, @scan.error_code ]
  end

  test "permanent failures fail at once and log neither key nor content" do
    log = StringIO.new
    old = Rails.logger
    Rails.logger = ActiveSupport::Logger.new(log)
    { { status: 401, body: "bad #{KEY} 卸先A" } => "invalid_key",
      { status: 200, body: reply_body([]) } => "no_items",
      { status: 200, body: "卸先A #{KEY}" } => "bad_response" }.each do |reply, code|
      stub_request(:post, MODEL_URL).to_return(reply)
      read!
      assert_equal [ "failed", code ], [ @scan.status, @scan.error_code ]
      assert_no_enqueued_jobs
    end
    assert_includes log.string, "code=invalid_key status=401"
    assert_not_includes log.string, KEY
    assert_not_includes log.string.force_encoding(Encoding::UTF_8), "卸先A"
  ensure
    Rails.logger = old
  end

  test "no key and no layout" do
    Oroshi.configure { |c| c.gemini_api_key = nil }
    Oroshi.configuration.stubs(:gemini_api_key).returns(nil)
    read!
    assert_equal "not_configured", @scan.error_code

    @layout.update!(active: false)
    @scan.update!(layout: nil)
    read!
    assert_equal "no_layout", @scan.error_code
    assert_not_requested :post, MODEL_URL
  end

  test "a broadcast problem does not fail a read" do
    Turbo::StreamsChannel.stubs(:broadcast_refresh_to).raises(IOError)
    stub_reading
    assert_equal "ready_for_review", read!.status
  end

  test "who may be read again" do
    assert @scan.request_extraction!
    assert_not @scan.request_extraction!, "already queued"
    travel(11.minutes) { assert @scan.rereadable? }
    @scan.update_columns(status: "processing", extraction_started_at: Time.current)
    assert_not @scan.rereadable?
    travel(11.minutes) { assert @scan.rereadable? }
    @scan.update_columns(status: "confirmed")
    travel(11.minutes) { assert_not @scan.request_extraction! }
  end

  test "the rake task prints rows, saves nothing and never prints the key" do
    Rails.application.load_tasks unless Rake::Task.task_defined?("oroshi:order_sheets:check_reading")
    stub_reading
    path = Rails.root.join("tmp/check_reading.pdf")
    path.binwrite(@scan.file.download)

    task = Rake::Task["oroshi:order_sheets:check_reading"]
    output, = capture_io { task.invoke(path.to_s) }
    assert_includes output, "1 rows"
    assert_includes output, "卸先A"
    assert_not_includes output, KEY
    assert_requested :post, MODEL_URL, times: 1
    assert_equal 0, Oroshi::OrderSheetReading.count
  ensure
    path&.delete if path&.exist?
    task&.reenable
  end

  test "learned rules and misread cells are used, flagged and left on record" do
    other = create(:oroshi_buyer, handle: "卸先B")
    rule = create(:oroshi_order_sheet_rule, :buyer_alias, origin: "learned", title: "B店 → 卸先B",
                  metadata: { "section_key" => "s_test1", "aliases" => [ "B店" ], "buyer_id" => other.id })
    earlier = create(:oroshi_order_sheet_scan, :confirmed, layout: @layout)
    create(:oroshi_order_sheet_scan_item, scan: earlier, buyer: @buyer, product_variation: @variation, reading_uid: "r1", quantity: 7)
    create(:oroshi_order_sheet_reading, scan: earlier, rows: [
      { "uid" => "r1", "cell" => "2:1", "section_key" => "s_test1", "buyer_id" => @buyer.id, "product_variation_id" => @variation.id,
        "quantity" => 1.0, "raw_handwriting" => "ノ" }
    ])
    stub_reading([ written_row, written_row(cell: "4:1", buyer_label: "B店") ])
    read!

    assert_requested(:post, MODEL_URL) do |request|
      prompt = JSON.parse(request.body).dig("contents", 0, "parts", 0, "text")
      prompt.include?('"written":["B店"],"means":"卸先B"') && prompt.include?('"handwriting":"ノ"') && !prompt.include?("buyer_id")
    end
    assert_equal [ [ @buyer, true ], [ other, false ] ], @scan.items.map { |item| [ item.buyer, item.needs_review ] }
    assert_equal [ [ [], true ], [ [ rule.id ], false ] ], @scan.readings.sole.rows.map { |row| row.values_at("rule_ids", "misread_before") }
    assert_equal({ "rule_ids" => [ rule.id ], "cells" => [ "2:1" ] }, @scan.meta["learned"])
  end
end
