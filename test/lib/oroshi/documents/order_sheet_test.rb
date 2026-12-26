# frozen_string_literal: true

require "test_helper"

class Oroshi::Documents::OrderSheetTest < ActiveSupport::TestCase
  include PdfAssertions

  setup { @layout = create(:oroshi_order_sheet_layout) }

  test "prints the stamp, labels and a draft mark" do
    pdf = Oroshi::Documents::OrderSheet.new(@layout).render

    assert_pdf pdf
    assert_equal 1, pdf_page_count(pdf)
    assert_pdf_paper pdf, :a4, :landscape
    text = pdf_text(pdf).delete(" ")
    [ "OROSHI-SHEET:#{@layout.version}", "注文票", "出荷日", "備考", "下書き", "商品A1kg", "卸先A500g" ]
      .each { |expected| assert_includes text, expected }
  end

  test "a published layout has no draft mark, and prints in English" do
    @layout.publish!
    I18n.with_locale(:en) do
      text = pdf_text(Oroshi::Documents::OrderSheet.new(@layout).render)
      assert_includes text, "Order sheet"
      assert_includes text, "Ship date"
      assert_not_includes text, "DRAFT"
    end
  end

  test "44 rows and 7 columns of long names stay on one page" do
    cells = {}
    (1..7).each do |pair|
      cells["1:#{pair}"] = { "type" => "header", "key" => "s_#{pair}", "label" => "とても長い商品名の見出し" * 3 }
      (2..44).each { |row| cells["#{row}:#{pair}"] = { "type" => "buyer", "label" => "卸先#{row}" * 8, "markers" => [ "500g" ] } }
    end
    @layout.update!(grid: { "rows" => 44, "pairs" => 7, "paper" => "a3", "cells" => cells })

    pdf = Oroshi::Documents::OrderSheet.new(@layout).render
    assert_equal 1, pdf_page_count(pdf)
    assert_in_delta 1190.6, pdf_page_size(pdf).first, 1.0
  end
end
