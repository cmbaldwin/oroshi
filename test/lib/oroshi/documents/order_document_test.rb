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

  test "buyer category select adds that category's buyers of the organization and keeps buyers with orders" do
    category = create(:oroshi_buyer_category)
    organization_method = @order.shipping_method
    empty_in_category = categorized_buyer_for(organization_method, category)
    empty_outside = create(:oroshi_buyer, shipping_methods: [ organization_method ])
    other_method = create(:oroshi_shipping_method, shipping_organization: create(:oroshi_shipping_organization))
    other_organization_buyer = categorized_buyer_for(other_method, category)

    handles = document("shipping_chart", print_empty_buyers: category.id.to_s).data[:rows].map { |row| row[:handle] }

    assert_includes handles, @order.buyer.handle
    assert_includes handles, empty_in_category.handle
    assert_not_includes handles, empty_outside.handle
    assert_not_includes handles, other_organization_buyer.handle
  end

  test "buyer_category_ids option narrows the orders like the dashboard filter" do
    category = create(:oroshi_buyer_category)
    categorized_buyer = categorized_buyer_for(@order.shipping_method, category)
    categorized_order = create(:oroshi_order, shipping_date: @date, buyer: categorized_buyer,
                                              shipping_method: @order.shipping_method)

    data = Oroshi::Documents::OrderDocument.new(@date.to_s, "shipping_list", @shipping_organization.id, nil,
                                                { "buyer_category_ids" => [ category.id.to_s ] }).data
    handles = data[:rows].map { |row| row[:buyer] }.uniq

    assert_not_equal @order.buyer_id, categorized_order.buyer_id
    assert_equal [ categorized_buyer.handle ], handles
    assert_includes data[:meta][:subtitle].to_s, category.name
  end

  def categorized_buyer_for(shipping_method, category)
    create(:oroshi_buyer, shipping_methods: [ shipping_method ]).tap { |buyer| buyer.buyer_categories << category }
  end

  test "rejects unknown document types" do
    assert_raises(ArgumentError) { document("receipt") }
  end
end
