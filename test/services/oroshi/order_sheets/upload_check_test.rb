# frozen_string_literal: true

require "test_helper"

class Oroshi::OrderSheets::UploadCheckTest < ActiveSupport::TestCase
  def check(data, name = "sheet.pdf")
    Oroshi::OrderSheets::UploadCheck.call(StringIO.new(data.b), filename: name)
  end

  def pdf(pages = 1)
    document = CombinePDF.new
    pages.times { document << CombinePDF.create_page }
    document.to_pdf
  end

  def png(width, height) = "\x89PNG\r\n\x1A\n\0\0\0\rIHDR".b + [ width, height ].pack("NN") + "\b\x02\0\0\0".b

  def jpeg(width, height)
    "\xFF\xD8\xFF\xE0\0\x10JFIF\0\x01\x01\0\0\x01\0\x01\0\0\xFF\xC0\0\x11\x08".b + [ height, width ].pack("nn") + ("\0" * 12).b
  end

  def webp(width, height)
    "RIFF\x1E\0\0\0WEBPVP8X\n\0\0\0\0\0\0\0".b + [ width - 1 ].pack("V")[0, 3] + [ height - 1 ].pack("V")[0, 3]
  end

  test "accepts one-page PDF and images, keeping only the base file name" do
    result = check(pdf, "C:\\scans\\..\\注文.pdf")
    assert result.ok?, result.error
    assert_equal [ "application/pdf", "注文.pdf" ], [ result.content_type, result.filename ]
    assert_equal result.content_type, result.attachment[:content_type]
    [ png(800, 600), jpeg(800, 600), webp(800, 600) ].each { |data| assert_nil check(data, "a.pdf").error }
  end

  test "judges by content, not by name" do
    assert_equal :unsupported_type, check("MZ\x90\0\x03\0\0\0".b + ("\0" * 60), "renamed.pdf").error
    assert_equal :unsupported_type, check("<!DOCTYPE html><html><script>x</script></html>", "page.pdf").error
    assert_equal :heic, check("\0\0\0\x18ftypheic\0\0\0\0heicmif1".b, "photo.jpg").error
  end

  test "refuses a PDF that unpacks to far more than it holds, or nests too deeply" do
    bomb = object_stream_pdf("1 0 " + " " * 60.megabytes)
    assert_operator bomb.bytesize, :<, 100.kilobytes
    before = Process.clock_gettime(Process::CLOCK_MONOTONIC)
    assert_equal :unreadable_pdf, check(bomb).error
    assert_operator Process.clock_gettime(Process::CLOCK_MONOTONIC) - before, :<, 5

    twice = object_stream_pdf(Zlib.deflate("1 0 " + " " * 60.megabytes), filter: "[/FlateDecode /FlateDecode]")
    assert_equal :unreadable_pdf, check(twice).error

    assert_equal :unreadable_pdf, check("%PDF-1.7\n1 0 obj\n".b + "[" * 200_000 + "\nendobj\n%%EOF").error
  end

  test "still accepts a normal PDF with object streams" do
    pages = "2 0 3 33 << /Type /Catalog /Pages 3 0 R >>".ljust(43) + "<< /Type /Pages /Kids [4 0 R] /Count 1 >>"
    data = object_stream_pdf(pages, first: 9, count: 2,
                             extra: "4 0 obj\n<< /Type /Page /Parent 3 0 R /MediaBox [0 0 200 200] >>\nendobj\n")
    assert_nil check(data).error
  end

  test "refuses empty, big, several pages, encrypted and broken files" do
    assert_equal :empty, check("").error
    assert_equal :too_large, check("%PDF-1.7\n" + ("0" * 14.megabytes)).error
    assert_equal :multi_page, check(pdf(2)).error
    assert_equal :unreadable_pdf, check("%PDF-1.7\nnot really").error
    CombinePDF.stubs(:parse).raises(CombinePDF::EncryptionError)
    assert_equal :encrypted_pdf, check(pdf_header).error
  end

  test "limits image sides" do
    [ png(12_001, 10), jpeg(10, 12_001), webp(12_001, 10) ].each { |data| assert_equal :image_too_large, check(data).error }
    assert_equal :unreadable_image, check("\x89PNG\r\n\x1A\n".b).error
  end

  test "long names are cut to 120 characters" do
    name = check(pdf, "#{"a" * 300}.pdf").filename
    assert_equal 120, name.length
    assert name.end_with?(".pdf")
  end

  test "every error code is translated" do
    codes = %i[empty too_large heic unsupported_type unreadable_pdf encrypted_pdf multi_page unreadable_image
               image_too_large too_many_files not_configured no_layout invalid_key rejected rate_limited unavailable
               timeout network blocked truncated bad_response no_items file_missing unexpected]
    %i[ja en].each do |locale|
      codes.each { |code| assert I18n.exists?("oroshi.order_sheets.errors.#{code}", locale), "#{locale} #{code}" }
    end
  end

  private

  def object_stream_pdf(content, filter: "/FlateDecode", first: 4, count: 1, extra: "")
    packed = Zlib.deflate(content)
    "%PDF-1.7\n1 0 obj\n<< /Type /ObjStm /N #{count} /First #{first} /Filter #{filter} /Length #{packed.bytesize} >>\nstream\n".b +
      packed + "\nendstream\nendobj\n#{extra}trailer\n<< /Root 2 0 R >>\n%%EOF".b
  end

  def pdf_header = "%PDF-1.7\n%%EOF"
end
