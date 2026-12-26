# frozen_string_literal: true

require "test_helper"
require_relative "../../../support/order_sheet_world"

class Oroshi::OrderSheets::RuleLearnerTest < ActiveSupport::TestCase
  include OrderSheetWorld

  Rule = Oroshi::OrderSheetRule

  setup do
    build_order_sheet_world
    @layout = scan.layout
    @other = create(:oroshi_buyer, handle: "卸先B", name: "株式会社サンプルB")
    @large = create(:oroshi_product_variation, product: variation.product, handle: "商品A 大", default_per_box: 20)
  end

  # A confirmed sheet. rows: [ what was read, what the operator made of it (nil = deleted) ]
  def sheet(*rows, confirmed_at: Time.current)
    scan = create(:oroshi_order_sheet_scan, :confirmed, layout: @layout, shipping_date: date, confirmed_at: confirmed_at)
    read = rows.each_with_index.map do |(given, final), index|
      base = { "uid" => "r#{index}", "cell" => "4:1", "section_key" => "s_boxes", "buyer_label" => "卸先A", "quantity" => 3.0,
               "confidence" => 0.95, "buyer_id" => buyer.id, "product_variation_id" => variation.id, "skip" => false }.merge(given)
      if final
        values = base.slice("cell", "section_key", "buyer_label", "variant_label", "pack_size", "quantity", "buyer_id", "product_variation_id")
        create(:oroshi_order_sheet_scan_item, scan: scan, reading_uid: base["uid"], **values.symbolize_keys, **final)
      end
      base
    end
    create(:oroshi_order_sheet_reading, scan: scan, rows: read)
    scan
  end

  # "B店" was read without a buyer and given to 卸先B.
  def written_name(**final)
    [ { "buyer_label" => "B店", "buyer_id" => nil }, { buyer_id: @other.id, **final } ]
  end

  def learn = Oroshi::OrderSheets::RuleLearner.call

  test "one sheet makes a proposal that is not in use, a second one turns it on" do
    first = sheet(written_name)
    learn
    rule = Rule.sole
    assert_equal [ "buyer_alias", "learned", false, true, 200, "B店 → 卸先B" ],
                 [ rule.category, rule.origin, rule.active, rule.proposed?, rule.priority, rule.title ]
    assert_equal({ "section_key" => "s_boxes", "aliases" => [ "B店" ], "buyer_id" => @other.id }, rule.metadata)
    assert_empty Rule.in_effect

    learn
    assert Rule.sole.proposed?, "the same sheet does not count twice"

    second = sheet([ { "buyer_label" => "Ｂ 店", "buyer_id" => nil }, { buyer_id: @other.id } ])
    learn
    assert_equal [ rule ], Rule.in_effect.to_a
    assert_equal [ [ first.id, second.id ], false ], [ rule.reload.evidence["scan_ids"].sort, rule.proposed? ]
    assert rule.evidence["enabled_at"]
  end

  test "a corrected variation is learned by mark and pack size, never without either" do
    2.times { sheet([ { "variant_label" => "特", "pack_size" => 7 }, { product_variation_id: @large.id } ]) }
    2.times { sheet([ { "cell" => "2:1" }, { product_variation_id: @large.id } ]) }
    learn
    assert_equal({ "section_key" => "s_boxes", "buyer_id" => buyer.id, "variant" => "特", "pack_size" => 7,
                   "product_variation_id" => @large.id }, Rule.in_effect.sole.metadata)
    assert_equal 1, Rule.count
  end

  test "an order put right after the confirm teaches too" do
    2.times do
      scan = sheet([ { "buyer_label" => "B店" }, {} ])
      scan.items.sole.update!(order: past_order)
      scan.items.sole.order.update_columns(buyer_id: @other.id)
    end
    learn
    assert_equal @other.id, Rule.in_effect.sole.metadata["buyer_id"]
  end

  test "a rule that would break a confirmed row is not made, and an unsafe proposal goes" do
    sheet(written_name)
    learn
    assert Rule.sole.proposed?
    sheet(written_name, [ { "cell" => "2:1", "buyer_label" => "B店" }, {} ]) # here 卸先A was right
    learn
    assert_empty Rule.all
  end

  test "contradicting corrections, a buyer's own name and left-out rows teach nothing" do
    third = create(:oroshi_buyer, handle: "卸先C", name: "株式会社サンプルC")
    sheet(written_name)
    sheet([ { "buyer_label" => "B店", "buyer_id" => nil }, { buyer_id: third.id } ])
    2.times do
      sheet([ { "buyer_label" => "卸先C", "buyer_id" => third.id }, { buyer_id: @other.id } ],
            [ { "buyer_label" => "D店", "buyer_id" => nil }, { buyer_id: @other.id, skip: true } ],
            [ { "buyer_label" => "E店", "buyer_id" => nil }, nil ])
    end
    learn
    assert_empty Rule.all
  end

  test "at most three new proposals per run" do
    sheet(*%w[い店 ろ店 は店 に店].map { |name| [ { "buyer_label" => name, "buyer_id" => nil }, { buyer_id: @other.id } ] })
    learn
    assert_equal 3, Rule.proposals.size
  end

  test "a refused or switched-off rule is not learned again; without its sheet a proposal goes" do
    scan = sheet(written_name)
    learn
    Rule.sole.update_columns(hidden_at: Time.current)
    sheet(written_name)
    learn
    assert_empty Rule.in_effect
    assert_equal 1, Rule.count

    Rule.sole.update_columns(hidden_at: nil, evidence: {})
    learn
    assert_not Rule.sole.active, "switched off by a person"

    Rule.sole.update_columns(evidence: { "proposed" => true, "scan_ids" => [ scan.id ] })
    Oroshi::OrderSheetScan.confirmed.destroy_all
    learn
    assert_empty Rule.all
  end

  test "two later corrections switch a learned rule off; turning it on counts anew; manual rules stay" do
    metadata = { "section_key" => "s_boxes", "aliases" => [ "B店" ], "buyer_id" => @other.id }
    rule = create(:oroshi_order_sheet_rule, :buyer_alias, origin: "learned", learned_key: "k", metadata: metadata)
    manual = create(:oroshi_order_sheet_rule, :buyer_alias, metadata: metadata)
    wrong = [ { "buyer_label" => "B店", "buyer_id" => @other.id, "rule_ids" => [ rule.id, manual.id ] }, { buyer_id: buyer.id } ]
    travel 1.minute
    first = sheet(wrong)
    learn
    assert rule.reload.active
    second = sheet(wrong)
    learn
    assert_not rule.reload.active
    assert_equal [ first.id, second.id ], rule.evidence["switched_off_by"].sort
    assert manual.reload.active

    travel 1.minute
    rule.update!(active: true)
    learn
    assert rule.reload.active
    assert_nil rule.evidence["switched_off_by"]
  end

  test "learning touches no scan, row or order" do
    2.times { sheet(written_name).items.sole.update!(order: past_order) }
    state = -> { [ Oroshi::OrderSheetScan, Oroshi::OrderSheetScanItem, Oroshi::OrderSheetReading, Oroshi::Order ].map { |m| m.order(:id).map(&:attributes) } }
    before = state.call
    learn
    assert_equal 1, Rule.in_effect.count
    assert_equal before, state.call
  end

  test "weekly figures count corrected and deleted rows once" do
    travel_to Time.zone.local(2026, 7, 15, 12)
    sheet([ {}, {} ], [ {}, { quantity: 5, pack_size: 4 } ], [ {}, nil ], [ { "skip" => true }, nil ], [ {}, { skip: true } ])
    sheet([ {}, {} ], confirmed_at: 7.days.ago)
    assert_equal [ { week: Date.new(2026, 7, 13), sheets: 1, rows: 4, corrected: 2 },
                   { week: Date.new(2026, 7, 6), sheets: 1, rows: 1, corrected: 0 } ], Oroshi::OrderSheets::History.new.weekly
  end

  # --- Reading prompt --------------------------------------------------------------

  def notes(ignored: [])
    sections = Oroshi::OrderSheets::LayoutGrid.new(@layout.grid).sections.map(&:deep_symbolize_keys)
    Oroshi::OrderSheets::LearnedNotes.for(sections.reject { |section| ignored.include?(section[:key]) })
  end

  test "the prompt gets learned rules in effect by name, and none that are off, proposed or manual" do
    metadata = { "section_key" => "s_boxes", "aliases" => [ "B店" ], "buyer_id" => @other.id }
    rule = create(:oroshi_order_sheet_rule, :buyer_alias, origin: "learned", metadata: metadata)
    create(:oroshi_order_sheet_rule, :buyer_alias, origin: "learned", active: false, metadata: metadata)
    create(:oroshi_order_sheet_rule, :buyer_alias, metadata: metadata)
    mapping = create(:oroshi_order_sheet_rule, :product_mapping, origin: "learned", metadata: {
      "section_key" => "s_boxes", "buyer_id" => buyer.id, "variant" => "特", "product_variation_id" => @large.id
    })
    assert_equal({ rule.id => { section_key: "s_boxes", written: [ "B店" ], means: "卸先B" },
                   mapping.id => { section_key: "s_boxes", buyer: "卸先A", mark: "特", means: "商品A 大" } }, notes.rules)
    assert_empty notes(ignored: [ "s_boxes" ]).rules
    @other.update_columns(active: false)
    assert_equal [ mapping.id ], notes.trace["rule_ids"]

    prompt = Oroshi::OrderSheets::Prompt.build(sections: [], learned: notes)
    assert_includes prompt, "商品A 大"
    assert_not_includes prompt, "buyer_id"
    assert_not_includes Oroshi::OrderSheets::Prompt.build(sections: []), "misread"
  end

  test "cells whose figures were corrected bring up to three examples, newest first" do
    [ 7, 8, 9, 10 ].each do |number|
      travel 1.minute
      sheet([ { "cell" => "2:1", "raw_handwriting" => "1" * 90, "quantity" => 1.0 }, { quantity: number } ])
    end
    sheet([ { "cell" => "3:1" }, {} ], [ { "cell" => "3:1" }, { product_variation_id: @large.id } ])
    cells = notes.cells
    assert_equal [ "2:1" ], cells.keys
    assert_equal [ 10.0, 9.0, 8.0 ], cells["2:1"].map { |example| example[:correct]["quantity"] }
    assert_equal({ handwriting: "1" * 40, read: { "quantity" => 1.0 }, correct: { "quantity" => 10.0 } }, cells["2:1"].first)
    assert_empty notes(ignored: [ "s_boxes" ]).cells
  end

  test "trouble while collecting notes leaves the prompt without them" do
    Oroshi::OrderSheets::History.any_instance.stubs(:rows).raises(ActiveRecord::StatementInvalid)
    assert_equal({ "rule_ids" => [], "cells" => [] }, notes.trace)
  end
end
