# frozen_string_literal: true

require "test_helper"

class Oroshi::OrderSheets::LayoutGridTest < ActiveSupport::TestCase
  Grid = Oroshi::OrderSheets::LayoutGrid

  def header(label = "商品A", **extra) = { "type" => "header", "key" => "s_a", "label" => label }.merge(extra.stringify_keys)
  def buyer(label = "卸先A", **extra) = { "type" => "buyer", "label" => label }.merge(extra.stringify_keys)

  def grid(cells, **extra)
    Grid.new({ "rows" => 12, "pairs" => 3, "cells" => cells }.merge(extra.stringify_keys))
  end

  def codes(cells, **extra) = grid(cells, **extra).errors.map { |e| [ e["cell"], e["code"] ] }

  test "keeps only whitelisted keys and coerces types" do
    result = Grid.new("rows" => "12", "pairs" => "2", "evil" => 1, "cells" => {
      "1:1" => header(span: "2", product_id: "7", html: "<x>", key: "bad key!"),
      "2:1" => buyer(markers: [ " 500g ", "", { "a" => 1 } ], buyer_id: "abc", evil: true),
      "3:1" => { "type" => "blank", "label" => "x" }
    }).to_h

    assert_equal %w[rows pairs paper orientation cells], result.keys
    assert_equal %w[type key label span rows_until product_id product_variation_id quantity_unit skip],
                 result["cells"]["1:1"].keys
    assert_match(/\As_\h{8}\z/, result["cells"]["1:1"]["key"])
    assert_equal [ 2, 7 ], result["cells"]["1:1"].values_at("span", "product_id")
    assert_equal({ "type" => "buyer", "label" => "卸先A", "buyer_id" => nil, "markers" => [ "500g" ] },
                 result["cells"]["2:1"])
    assert_equal({ "type" => "blank" }, result["cells"]["3:1"])
  end

  test "junk input is reported, not raised" do
    [ nil, "x", [], { "cells" => [ 1 ] }, { "cells" => { "1:1" => "x" } } ].each do |raw|
      assert_not Grid.new(raw).valid?, raw.inspect
    end
  end

  test "size limits" do
    assert_equal [ [ nil, "rows_range" ] ], codes({}, rows: 3)
    assert_equal [ [ nil, "rows_range" ] ], codes({}, rows: 45)
    assert_equal [ [ nil, "pairs_range" ] ], codes({}, pairs: 8)
    assert_equal [ [ nil, "paper" ] ], codes({}, paper: "b5")
    assert_equal [ [ nil, "paper" ] ], codes({}, orientation: "diagonal")
    assert_equal [ [ nil, "too_many_cells" ] ],
                 codes((1..401).to_h { |i| [ "#{i}:1", { "type" => "blank" } ] })
  end

  test "refuses a paper that cannot give rows 6mm" do
    assert grid({}, rows: 29).valid?
    assert_equal [ [ nil, "no_fit" ] ], codes({}, rows: 30)
    assert_equal [ [ nil, "no_fit" ] ], codes({}, rows: 44)
    assert grid({}, rows: 44, paper: "a3").valid?
    assert grid({}, rows: 44, paper: "b4", orientation: "portrait").valid?
  end

  test "cell errors" do
    assert_includes codes({ "1:1" => header, "13:1" => buyer }), [ "13:1", "out_of_bounds" ]
    assert_includes codes({ "a" => buyer }), [ nil, "out_of_bounds" ]
    assert_equal [ [ "1:1", "cell_type" ] ], codes({ "1:1" => { "type" => "script" } })
    assert_equal [ [ "1:1", "label_required" ] ], codes({ "1:1" => header("") })
    assert_equal [ [ "2:1", "label_too_long" ] ], codes({ "1:1" => header, "2:1" => buyer("あ" * 41) })
    assert_equal [ [ "2:1", "markers" ] ], codes({ "1:1" => header, "2:1" => buyer(markers: %w[1 2 3 4 5 6 7]) })
    assert_equal [ [ "1:1", "span" ] ], codes({ "1:3" => header }.transform_keys { "1:1" }.merge("1:1" => header(span: 4)))
    assert_equal [ [ "3:1", "rows_until" ] ], codes({ "3:1" => header(rows_until: 2) })
    assert_equal [ [ "1:1", "quantity_unit" ] ], codes({ "1:1" => header(quantity_unit: "kg") })
  end

  test "overlap, orphans and duplicates" do
    assert_includes codes({ "1:1" => header(span: 2), "1:2" => header(key: "s_b") }), [ "1:2", "overlap" ]
    assert_equal [ [ "2:2", "orphan" ] ], codes({ "1:1" => header, "2:2" => buyer })
    assert_equal [ [ "4:1", "orphan" ] ], codes({ "1:1" => header(rows_until: 3), "4:1" => { "type" => "blank" } })
    assert_equal [ [ "3:1", "duplicate_row" ] ], codes({ "1:1" => header, "2:1" => buyer, "3:1" => buyer })
    assert_empty codes({ "1:1" => header, "2:1" => buyer, "3:1" => buyer(markers: [ "500g" ]) })
    assert_equal [ [ "5:1", "duplicate_key" ] ], codes({ "1:1" => header, "5:1" => header })
  end

  test "records must exist, be active and agree" do
    buyer_record = create(:oroshi_buyer, active: false)
    variation = create(:oroshi_product_variation)
    other = create(:oroshi_product)

    assert_equal [ [ "1:1", "variation_mismatch" ], [ "2:1", "inactive_buyer" ] ],
                 codes({ "1:1" => header(product_id: other.id, product_variation_id: variation.id),
                         "2:1" => buyer(buyer_id: buyer_record.id) })
    variation.update!(active: false)
    assert_equal [ [ "1:1", "inactive_variation" ], [ "2:1", "unknown_buyer" ] ],
                 codes({ "1:1" => header(product_variation_id: variation.id), "2:1" => buyer(buyer_id: 0) })
    assert_equal [ [ "1:1", "unknown_product" ] ], codes({ "1:1" => header(product_id: 0) })
  end

  test "compiles one section per header, across a wide header, ending where the next one starts" do
    sections = grid({
      "1:1" => header(span: 2, quantity_unit: "item", product_id: 3),
      "2:2" => buyer("卸先B", markers: [ "x" ]), "2:1" => buyer, "3:1" => { "type" => "blank" },
      "5:1" => header("商品B", key: "s_b", skip: true), "6:1" => buyer("卸先C"), "6:2" => buyer("卸先D")
    }).sections

    assert_equal %w[s_a s_b], sections.map { |s| s["key"] }
    assert_equal [ "item", 2, 1, false, 3 ], sections[0].values_at("quantity_unit", "span", "column_pair", "skip", "product_id")
    assert_equal %w[2:1 3:1 2:2 6:2], sections[0]["rows"].map { |r| r["cell"] }
    assert_equal({ "cell" => "3:1", "label" => nil, "buyer_id" => nil, "markers" => [] }, sections[0]["rows"][1])
    assert_equal %w[6:1], sections[1]["rows"].map { |r| r["cell"] }
    assert sections[1]["skip"]
  end
end
