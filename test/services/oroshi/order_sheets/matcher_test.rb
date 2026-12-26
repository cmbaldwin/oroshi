# frozen_string_literal: true

require "test_helper"

class Oroshi::OrderSheets::MatcherTest < ActiveSupport::TestCase
  setup do
    @buyer = create(:oroshi_buyer, handle: "卸先A", name: "株式会社サンプルA")
    @other = create(:oroshi_buyer, handle: "卸先B", name: "株式会社サンプルB")
    @product = create(:oroshi_product)
    @small = variation("500g", 10)
    @large = variation("1500g", 20)
  end

  def variation(handle, per_box)
    create(:oroshi_product_variation, product: @product, handle: handle, name: "商品A #{handle}", default_per_box: per_box)
  end

  def match(row = {}, fixed: @small, markers: [], unit: "receptacle", buyer_id: @buyer.id)
    section = { key: "s1", label: "商品A", product_id: @product.id, product_variation_id: fixed&.id, quantity_unit: unit,
                rows: [ { cell: "2:1", label: "卸先A", buyer_id: buyer_id, markers: markers }, { cell: "3:1" } ] }
    Oroshi::OrderSheets::Matcher.new(sections: [ section ]).match(
      { cell: "2:1", buyer_label: "卸先A", quantity: 3, confidence: 0.95, needs_review: false }.merge(row)
    )
  end

  def assert_match_of(result, buyer, variation, review)
    assert_equal [ buyer&.id, variation&.id, review ], result.values_at(:buyer_id, :product_variation_id, :needs_review)
  end

  test "the printed row and fixed variation" do
    assert_match_of match, @buyer, @small, false
  end

  test "a written name: handle, name, unique prefix, width and brackets ignored" do
    [ "卸先B", "株式会社 サンプルB", "（卸先Ｂ）" ].each do |label|
      assert_match_of match({ cell: "3:1", buyer_label: label }), @other, @small, false
    end
    assert_match_of match({ cell: "3:1", buyer_label: "卸先" }), nil, @small, true # two start with it
    assert_match_of match({ buyer_label: "卸先B" }), @other, @small, true # another buyer than printed
    assert_match_of match({ buyer_label: "読めない名前" }), @buyer, @small, true
  end

  test "alias rules come first; an inactive target is ignored" do
    create(:oroshi_order_sheet_rule, :buyer_alias, metadata: { "aliases" => [ "B店" ], "buyer_id" => @other.id })
    assert_match_of match({ buyer_label: "Ｂ店" }), @other, @small, false
    @other.update_column(:active, false)
    assert_match_of match({ buyer_label: "B店" }), @buyer, @small, true
  end

  test "marks and pack size choose within the product" do
    assert_match_of match({ variant_label: "１５００g" }), @buyer, @large, false
    assert_match_of match({}, fixed: nil, markers: [ "500g" ]), @buyer, @small, false
    assert_match_of match({ pack_size: 20 }), @buyer, @large, false
    assert_match_of match({ pack_size: 7 }), @buyer, @small, true # per-box override on the fixed one
    assert_match_of match({ variant_label: "？" }, fixed: nil), @buyer, nil, true
  end

  test "mapping rules need every condition and go by priority" do
    create(:oroshi_order_sheet_rule, :product_mapping, priority: 200,
           metadata: { "variant" => "特", "product_variation_id" => @small.id })
    create(:oroshi_order_sheet_rule, :product_mapping, priority: 100,
           metadata: { "variant" => "特", "buyer_id" => @other.id, "product_variation_id" => @large.id })
    assert_match_of match({ variant_label: "特" }), @buyer, @small, false
    assert_match_of match({ variant_label: "特", buyer_label: "卸先B", cell: "3:1" }), @other, @large, false
  end

  test "history guesses only when one variation is over 80 percent, and flags it" do
    5.times { order(@large, 2) }
    assert_match_of match({ variant_label: "？" }, fixed: nil), @buyer, @large, true
    2.times { order(@small, 2) }
    assert_match_of match({ variant_label: "？" }, fixed: nil), @buyer, nil, true
  end

  test "flags low confidence, the model's doubt, missing values and unknown cells" do
    [ { confidence: 0.84 }, { confidence: nil }, { needs_review: true }, { quantity: nil } ].each do |row|
      assert match(row)[:needs_review], row.inspect
    end
    assert_equal [ nil, "s1", true ], match({ cell: "9:9", section_key: "s1" }).values_at(:cell, :section_key, :needs_review)
    assert_equal [ nil, nil ], match({ cell: "9:9", section_key: "zz" }).values_at(:cell, :section_key)
  end

  test "flags a quantity over three times the largest recent one, in the section's unit" do
    order(@small, 2) # 2 boxes, 20 items
    assert_not match({ quantity: 6 })[:needs_review]
    assert match({ quantity: 7 })[:needs_review]
    assert_not match({ quantity: 60 }, unit: "item")[:needs_review]
    assert match({ quantity: 61 }, unit: "item")[:needs_review]
  end

  private

  def order(variation, boxes)
    create(:oroshi_order, buyer: @buyer, product_variation: variation, shipping_date: Time.zone.today - 1,
                          receptacle_quantity: boxes, item_quantity: boxes * 10)
  end
end
