# frozen_string_literal: true

require "test_helper"

class Oroshi::TypstRendererTest < ActiveSupport::TestCase
  include PdfAssertions

  def slips_data(name: "テスト卸")
    { meta: { kind: "卸先用出荷表", title: "出荷表", date: "2026年12月09日", company: { name: "テスト商事" } },
      shipping_organization: nil,
      slips: [ { name: name, handle: "test", color: "#336699",
                 rows: [ { product: "商品", variation: "規格", item_quantity: 1234.5, freight_quantity: 2 } ],
                 totals: { item_quantity: 1234.5, freight_quantity: 2 } } ] }
  end

  test "renders a template to PDF bytes" do
    pdf = Oroshi::TypstRenderer.render("shipping_slips", data: slips_data)

    assert_pdf pdf
    assert_pdf_paper pdf, :a4, :portrait
  end

  test "renders JIS B4 landscape" do
    pdf = Oroshi::TypstRenderer.render("shipping_slips", data: slips_data, paper: :b4, orientation: :landscape)

    assert_pdf_paper pdf, :b4, :landscape
  end

  test "treats user data as text, never as Typst code" do
    hostile = %(#panic("injected") ] ) # {"{"} \\ *bold* $x$ <label> @ref)

    pdf = Oroshi::TypstRenderer.render("shipping_slips", data: slips_data(name: hostile))

    assert_pdf pdf
  end

  # The bundled fonts have no combining circle, and used to drop the character with it.
  test "prints circled characters in names" do
    circled, plain = [ "大\u20DD東", "大東" ].map do |name|
      Oroshi::TypstRenderer.render("shipping_slips", data: slips_data(name: name))
    end

    assert_pdf circled
    assert_operator circled.bytesize, :>, plain.bytesize
  end

  test "normalizes paper values" do
    assert_equal :b4, Oroshi::TypstRenderer.normalize_paper("B4")
    assert_equal :b4, Oroshi::TypstRenderer.normalize_paper("jis-b4")
    assert_equal :a4, Oroshi::TypstRenderer.normalize_paper("letter")
    assert_equal :b4, Oroshi::TypstRenderer.normalize_paper(nil, default: :b4)
  end

  test "rejects unknown or unsafe template names" do
    assert_raises(Oroshi::TypstRenderer::Error) { Oroshi::TypstRenderer.render("../secrets", data: {}) }
    assert_raises(Oroshi::TypstRenderer::Error) { Oroshi::TypstRenderer.render("missing_template", data: {}) }
  end

  test "wraps Typst compile errors" do
    assert_raises(Oroshi::TypstRenderer::Error) { Oroshi::TypstRenderer.render("shipping_slips", data: { meta: {} }) }
  end

  # Typst memoizes every compile in a process-wide cache. Left alone, a long-lived
  # worker grew by about 12 MB per document until the server ran out of memory.
  test "does not keep memory between renders" do
    render = ->(i) { Oroshi::TypstRenderer.render("shipping_slips", data: slips_data(name: "卸#{i}")) }
    5.times(&render)
    before = resident_megabytes
    (5...125).each(&render)

    assert_operator resident_megabytes - before, :<, 50
  end

  private

  def resident_megabytes
    GC.start
    `ps -o rss= -p #{Process.pid}`.to_i / 1024
  end
end
