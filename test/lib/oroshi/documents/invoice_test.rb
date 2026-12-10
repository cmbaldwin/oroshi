# frozen_string_literal: true

require "test_helper"

class Oroshi::Documents::InvoiceTest < ActiveSupport::TestCase
  include PdfAssertions

  setup do
    @supplier_organization = create(:oroshi_supplier_organization)
    create_list(:oroshi_supplier, 2, supplier_organization: @supplier_organization)
    @start_date = Time.zone.today.beginning_of_month
    @end_date = Time.zone.today.end_of_month
    create(:oroshi_supply_date, :with_supplies, date: @start_date)
  end

  def invoice(format:, layout:, paper: nil, **options)
    Oroshi::Documents::Invoice.new(@start_date, @end_date, supplier_organization: @supplier_organization.id.to_s,
                                                           invoice_format: format, layout: layout, paper: paper,
                                                           **options)
  end

  %w[standard simple].each do |layout|
    %w[organization supplier].each do |format|
      %i[a4 b4].each do |paper|
        test "renders #{layout} #{format} invoice on #{paper}" do
          pdf = invoice(format: format, layout: layout, paper: paper).render

          assert_pdf pdf
          assert_pdf_paper pdf, paper, :portrait
        end
      end
    end
  end

  test "renders the year-to-date table on supplier statements" do
    doc = invoice(format: "supplier", layout: "standard", year_to_date: true)

    assert doc.data[:sections].all? { |section| section[:year_to_date][:rows].any? }
    assert_pdf doc.render
  end

  test "totals add up and tax is 8 percent" do
    section = invoice(format: "organization", layout: "simple").data[:sections].first
    supplies = Oroshi::Supply.joins(:supplier).where(supplier: { supplier_organization_id: @supplier_organization.id })
                             .where.not(quantity: 0)
    expected = supplies.sum { |supply| supply.price * supply.quantity }

    assert_in_delta expected, section[:subtotal], 1
    assert_in_delta expected * 0.08, section[:tax], 1
    assert_equal section[:subtotal] + section[:tax], section[:total]
  end

  test "supplier format has one section per supplier with supplies" do
    sections = invoice(format: "supplier", layout: "standard").data[:sections]

    assert_equal @supplier_organization.suppliers.count { |supplier| supplier.supplies.where.not(quantity: 0).any? },
                 sections.size
  end

  test "password-protects the PDF through the encryptor" do
    Oroshi::PdfEncryptor.expects(:encrypt).with { |bytes, password| bytes.start_with?("%PDF") && password == "pw" }
                        .returns("%PDF-encrypted")

    assert_equal "%PDF-encrypted", invoice(format: "organization", layout: "simple", password: "pw").render
  end
end
