# frozen_string_literal: true

require "open3"

# Helpers for asserting on rendered PDF bytes.
module PdfAssertions
  # Hiragana, katakana, CJK ideographs, CJK punctuation and full-width forms.
  JAPANESE = /[\u3000-\u30FF\u3400-\u4DBF\u4E00-\u9FFF\uF900-\uFAFF\uFF00-\uFFEF]/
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

  # Plain text of every page, via poppler's pdftotext. Skips the test when it is missing.
  def pdf_text(bytes)
    skip "pdftotext (poppler) is not installed" unless system("which pdftotext > /dev/null 2>&1")
    text, status = Open3.capture2("pdftotext", "-enc", "UTF-8", "-", "-", stdin_data: bytes, binmode: true)
    assert status.success?, "pdftotext failed"
    text.force_encoding(Encoding::UTF_8)
  end

  # Asserts the text has no Japanese characters once the document's data values (names,
  # notes and other user records, which stay as entered) are taken out. Whitespace is
  # ignored so values wrapped across lines still match.
  def assert_no_japanese_text(text, data:)
    squash = ->(s) { s.to_s.gsub(/\s+/, "") }
    remaining = squash.(text)
    pdf_data_strings(data.except(:labels, "labels")).map(&squash).reject(&:empty?)
                                                    .sort_by { |s| -s.length }.uniq
                                                    .each { |value| remaining = remaining.gsub(value, "") }
    found = remaining.scan(JAPANESE).uniq

    assert_empty found, "Japanese text left in the PDF: #{found.join} (context: #{remaining[/.{0,20}#{JAPANESE}.{0,20}/o]})"
  end

  def pdf_data_strings(value)
    case value
    when Hash then value.values.flat_map { |v| pdf_data_strings(v) }
    when Array then value.flat_map { |v| pdf_data_strings(v) }
    when String then [ value ]
    else []
    end
  end
end
