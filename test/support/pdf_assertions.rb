# frozen_string_literal: true

# Helpers for asserting on rendered PDF bytes.
module PdfAssertions
  A4 = [ 595.3, 841.9 ].freeze
  B4 = [ 728.5, 1031.8 ].freeze # JIS B4

  def assert_pdf(bytes)
    assert_predicate bytes, :present?
    assert bytes.start_with?("%PDF"), "expected a PDF, got #{bytes[0, 8].inspect}"
  end

  # [width, height] of the first page in points, from its MediaBox.
  def pdf_page_size(bytes)
    match = bytes.b.match(%r{/MediaBox\s*\[\s*0\s+0\s+([\d.]+)\s+([\d.]+)\s*\]}n)
    assert match, "no MediaBox found"
    [ match[1].to_f, match[2].to_f ]
  end

  def pdf_page_count(bytes)
    bytes.b.scan(%r{/Type\s*/Page(?![s\w])}n).size
  end

  # paper: :a4 or :b4; orientation: :portrait or :landscape
  def assert_pdf_paper(bytes, paper, orientation)
    expected = paper == :b4 ? B4 : A4
    expected = expected.reverse if orientation == :landscape
    width, height = pdf_page_size(bytes)
    assert_in_delta expected[0], width, 1.0, "page width"
    assert_in_delta expected[1], height, 1.0, "page height"
  end
end
