# frozen_string_literal: true

require "combine_pdf"

# Synthetic data only.
FactoryBot.define do
  factory :oroshi_order_sheet_layout, class: "Oroshi::OrderSheetLayout" do
    transient do
      buyer { Oroshi::Buyer.first || create(:oroshi_buyer) }
      product_variation { Oroshi::ProductVariation.first || create(:oroshi_product_variation) }
    end

    sequence(:version) { |n| "v#{n}" }
    name { "テスト用レイアウト" }
    # One section (header, plain row, marked row, blank row) in pair 1.
    grid do
      { "rows" => 12, "pairs" => 2, "paper" => "a4", "orientation" => "landscape",
        "cells" => {
          "1:1" => { "type" => "header", "key" => "s_test1", "label" => "商品A 1kg", "span" => 1, "rows_until" => nil,
                     "product_id" => product_variation.product_id, "product_variation_id" => product_variation.id,
                     "quantity_unit" => "receptacle", "skip" => false },
          "2:1" => { "type" => "buyer", "label" => "卸先A", "buyer_id" => buyer.id, "markers" => [] },
          "3:1" => { "type" => "buyer", "label" => "卸先A", "buyer_id" => buyer.id, "markers" => [ "500g" ] },
          "4:1" => { "type" => "blank" }
        } }
    end

    trait(:active) { active { true } }
  end

  factory :oroshi_order_sheet_scan, class: "Oroshi::OrderSheetScan" do
    layout { association :oroshi_order_sheet_layout }
    file do
      pdf = CombinePDF.new << CombinePDF.create_page
      { io: StringIO.new(pdf.to_pdf), filename: "sheet.pdf", content_type: "application/pdf" }
    end

    trait :ready do
      status { "ready_for_review" }
      shipping_date { Time.zone.today }
      date_source { "sheet" }
    end

    trait :confirmed do
      ready
      status { "confirmed" }
      confirmed_at { Time.current }
    end

    trait :failed do
      status { "failed" }
      error_code { "timeout" }
    end
  end

  factory :oroshi_order_sheet_scan_item, class: "Oroshi::OrderSheetScanItem" do
    scan { association :oroshi_order_sheet_scan, :ready }
    buyer { Oroshi::Buyer.first || create(:oroshi_buyer) }
    product_variation { Oroshi::ProductVariation.first || create(:oroshi_product_variation) }
    sequence(:position)
    cell { "2:1" }
    section_key { "s_test1" }
    buyer_label { "卸先A" }
    quantity { 3 }
    confidence { 0.95 }
  end

  factory :oroshi_order_sheet_reading, class: "Oroshi::OrderSheetReading" do
    scan { association :oroshi_order_sheet_scan, :ready }
    model { "test-model" }
    rows { [ { "uid" => "r1", "cell" => "2:1", "buyer_label" => "卸先A", "quantity" => 3 } ] }
  end

  factory :oroshi_order_sheet_rule, class: "Oroshi::OrderSheetRule" do
    category { "extraction" }
    title { "印の読み方" }
    instruction { "三角の印は同梱を表す。" }

    trait :buyer_alias do
      category { "buyer_alias" }
      metadata { { "aliases" => [ "A店" ], "buyer_id" => (Oroshi::Buyer.first || create(:oroshi_buyer)).id } }
    end

    trait :product_mapping do
      category { "product_mapping" }
      metadata do
        { "pack_size" => 10,
          "product_variation_id" => (Oroshi::ProductVariation.first || create(:oroshi_product_variation)).id }
      end
    end
  end
end
