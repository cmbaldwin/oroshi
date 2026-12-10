# frozen_string_literal: true

require "test_helper"

class Oroshi::Documents::DashboardTest < ActiveSupport::TestCase
  include PdfAssertions

  ORIENTATIONS = {
    "supply_volumes" => :portrait, "production_manufacture" => :landscape, "production_shipping" => :landscape,
    "production_requests" => :portrait, "production_inventory" => :portrait, "sales" => :portrait,
    "revenue" => :landscape
  }.freeze

  setup do
    @date = Time.zone.today
    @order = create(:oroshi_order, shipping_date: @date, item_quantity: 10, freight_quantity: 2,
                                   sale_price_per_item: 500)
  end

  def document(type, paper: nil, options: {})
    Oroshi::Documents::Dashboard.for(type, @date, paper: paper, options: options)
  end

  ORIENTATIONS.each do |type, orientation|
    %i[a4 b4].each do |paper|
      test "renders #{type} on #{paper}" do
        pdf = document(type, paper: paper).render

        assert_pdf pdf
        assert_pdf_paper pdf, paper, orientation
      end
    end

    test "#{type} renders with no orders" do
      Oroshi::Order.delete_all
      assert_pdf document(type).render
    end

    test "#{type} csv has a BOM and a header" do
      csv = document(type).to_csv
      assert csv.start_with?("﻿")
      assert_operator csv.lines.size, :>=, 1
    end
  end

  test "dense production tables default to B4, the rest to A4" do
    assert_equal :b4, document("production_manufacture").paper
    assert_equal :b4, document("production_shipping").paper
    %w[supply_volumes production_requests production_inventory sales revenue].each do |type|
      assert_equal :a4, document(type).paper, type
    end
  end

  test "unknown types raise" do
    assert_raises(ArgumentError) { document("nope") }
  end

  test "supply volumes sum the variation volume" do
    data = document("supply_volumes").data
    variation = @order.product_variation
    expected = (variation.primary_content_volume * 10 * @order.product.supply_loss_adjustment).round(1)
    volume = data[:regions].first[:products].first[:variations].first[:volume]

    assert_in_delta expected, volume, 0.01
    assert_equal 10, data[:inventories].first[:rows].first[:ordered]
  end

  test "sales totals revenue per buyer" do
    data = document("sales").data

    assert_equal 5000, data[:totals][:revenue]
    assert_equal @order.buyer.handle, data[:buyers].first[:handle]
  end

  test "revenue summary and buyer filter" do
    data = document("revenue").data
    assert_equal @order.total.round, data[:products].first[:totals][:profit]

    other = document("revenue", options: { "buyer_ids" => [ "0" ] }).data
    assert_empty other[:products]
    assert_match Oroshi::Buyer.model_name.human, other[:meta][:subtitle].to_s
  end

  test "production matrix places the order on its shipping date" do
    data = document("production_shipping").data
    product = data[:zones].flat_map { |z| z[:products] }.find { |p| p[:name] == @order.product.name }

    assert product, "expected the ordered product in the matrix"
    first_row = product[:rows].first[:cells].flat_map { |c| c[:lines] }
    assert_equal [ 2 ], first_row.map { |l| l[:freight] }
  end
end
