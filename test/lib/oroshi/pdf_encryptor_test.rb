# frozen_string_literal: true

require "test_helper"

class Oroshi::PdfEncryptorTest < ActiveSupport::TestCase
  test "returns the PDF unchanged without a password" do
    assert_equal "%PDF-1.7", Oroshi::PdfEncryptor.encrypt("%PDF-1.7", nil)
  end

  test "raises when qpdf is not installed" do
    Oroshi::PdfEncryptor.stubs(:available?).returns(false)

    assert_raises(Oroshi::PdfEncryptor::Unavailable) { Oroshi::PdfEncryptor.encrypt("%PDF-1.7", "secret") }
  end

  test "encrypts with qpdf when available" do
    skip "qpdf not installed" unless Oroshi::PdfEncryptor.available?

    pdf = Oroshi::TypstRenderer.render("supply_check", data: { meta: { title: "t" }, pages: [] })
    encrypted = Oroshi::PdfEncryptor.encrypt(pdf, "secret")

    assert encrypted.start_with?("%PDF")
    assert_match(/Encrypt/, encrypted.b)
  end
end
