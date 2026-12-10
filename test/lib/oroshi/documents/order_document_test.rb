# frozen_string_literal: true

require "test_helper"

class Oroshi::Documents::OrderDocumentTest < ActiveSupport::TestCase
  include PdfAssertions

  setup do
    @date = Time.zone.today
    @order = create(:oroshi_order, shipping_date: @date, item_quantity: 10, freight_quantity: 2, note: "テストメモ")
    @shipping_organization = @order.shipping_organization
  end

  def document(type, paper: nil, print_empty_buyers: nil)
    Oroshi::Documents::OrderDocument.new(@date.to_s, type, @shipping_organization.id, print_empty_buyers, {},
                                         paper: paper)
  end

  {
    "shipping_chart" => :landscape,
    "shipping_list" => :landscape,
    "shipping_slips" => :portrait
  }.each do |type, orientation|
    %i[a4 b4].each do |paper|
      test "renders #{type} on #{paper}" do
        pdf = document(type, paper: paper).render

        assert_pdf pdf
        assert_pdf_paper pdf, paper, orientation
      end
    end
  end

  test "defaults: wide tables on B4, slips on A4" do
    assert_equal :b4, document("shipping_chart").paper
    assert_equal :b4, document("shipping_list").paper
    assert_equal :a4, document("shipping_slips").paper
  end

  test "chart data totals freight per product" do
    data = document("shipping_chart").data
    product_index = data[:products].index(@order.product.name)

    assert_equal 2, data[:totals][product_index]
    assert_equal 2, data[:grand_total]
    assert_equal @order.buyer.handle, data[:rows].first[:handle]
  end

  test "list and slips carry order quantities and notes" do
    list = document("shipping_list").data
    slips = document("shipping_slips").data

    assert_equal "テストメモ", list[:rows].first[:note]
    assert_equal({ item_quantity: 10, freight_quantity: 2 }, list[:totals])
    assert_equal @order.buyer.name, slips[:slips].first[:name]
  end

  test "print_empty_buyers 0 lists every buyer of the organization" do
    data = document("shipping_chart", print_empty_buyers: "0").data

    assert_operator data[:rows].size, :>=, 1
  end

  test "rejects unknown document types" do
    assert_raises(ArgumentError) { document("receipt") }
  end
end
