# frozen_string_literal: true

require "test_helper"

class Oroshi::InvoiceNotificationMailerTest < ActionMailer::TestCase
  test "invoice_notification renders the headers" do
    invoice = create(:oroshi_invoice, :with_supply_dates)
    invoice_supplier_organization = invoice.invoice_supplier_organizations.first
    mail = Oroshi::InvoiceMailer.invoice_notification(invoice_supplier_organization.id)

    assert_includes mail.subject, invoice_supplier_organization.supplier_organization.micro_region
    assert_equal [ invoice_supplier_organization.supplier_organization.email ], mail.to
    expected_from = Setting.find_by(name: "oroshi_company_settings")&.settings&.dig("mail") || ENV.fetch("MAIL_SENDER", nil)
    if expected_from
      assert_equal [ expected_from ], mail.from
    else
      assert_nil mail.from
    end
  end

  test "invoice_notification renders the body" do
    invoice = create(:oroshi_invoice, :with_supply_dates)
    invoice_supplier_organization = invoice.invoice_supplier_organizations.first
    mail = Oroshi::InvoiceMailer.invoice_notification(invoice_supplier_organization.id)

    assert_match invoice_supplier_organization.supplier_organization.entity_name, mail.body.encoded
  end

  test "invoice_notification never falls back to another company's details" do
    Setting.where(name: "oroshi_company_settings").delete_all
    invoice = create(:oroshi_invoice, :with_supply_dates)
    join = invoice.invoice_supplier_organizations.first
    body = Oroshi::InvoiceMailer.invoice_notification(join.id).html_part&.body&.decoded ||
           Oroshi::InvoiceMailer.invoice_notification(join.id).body.decoded

    assert_no_match(/MOAB|678-0215|791-25-4986|moab\.jp/i, body.force_encoding("UTF-8"))
  end

  test "invoice_notification shows the configured company details" do
    Setting.find_or_initialize_by(name: "oroshi_company_settings")
           .update!(settings: { "name" => "テスト水産", "postal_code" => "100-0001", "address" => "東京都千代田区1-1",
                                "phone" => "03-0000-0000", "mail" => "info@example.com" })
    invoice = create(:oroshi_invoice, :with_supply_dates)
    mail = Oroshi::InvoiceMailer.invoice_notification(invoice.invoice_supplier_organizations.first.id)
    body = (mail.html_part || mail).body.decoded.force_encoding("UTF-8")

    assert_includes body, "テスト水産"
    assert_includes body, "100-0001"
    assert_includes body, "info@example.com"
    assert mail.subject.start_with?("テスト水産")
  end

  # Gmail mangled the row-spanned location column, so the table has none.
  test "invoice_notification lists files and passwords without a row-spanned column" do
    invoice = create(:oroshi_invoice, :with_supply_dates)
    join = invoice.invoice_supplier_organizations.first
    2.times { |i| join.invoices.attach(io: StringIO.new("%PDF"), filename: "file#{i}.pdf", content_type: "application/pdf") }

    ActiveStorage::Current.url_options = { host: "example.com" }

    body = Oroshi::InvoiceMailer.invoice_notification(join.id).html_part.body.decoded.force_encoding("UTF-8")

    assert_includes body, "file1.pdf"
    assert_no_match(/rowspan/, body)
  end
end
