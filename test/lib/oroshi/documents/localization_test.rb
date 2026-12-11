# frozen_string_literal: true

require "test_helper"

# Every Typst document renders in Japanese and English on both papers, and the English
# PDFs carry no Japanese text apart from the user's own data values.
class Oroshi::Documents::LocalizationTest < ActiveSupport::TestCase
  include PdfAssertions

  DASHBOARD_TYPES = Oroshi::Documents::Dashboard::TYPES.keys.freeze
  ORDER_TYPES = Oroshi::Documents::OrderDocument::DOCUMENT_TYPES
  INVOICES = %w[standard simple].product(%w[organization supplier]).freeze

  setup do
    @date = Time.zone.today
    @order = create(:oroshi_order, shipping_date: @date, item_quantity: 10, freight_quantity: 2,
                                   sale_price_per_item: 500, note: "Handle with care")
    @supplier_organization = create(:oroshi_supplier_organization)
    create_list(:oroshi_supplier, 2, supplier_organization: @supplier_organization)
    @supply_date = create(:oroshi_supply_date, :with_supplies, date: @date.beginning_of_month)
  end

  def documents
    DASHBOARD_TYPES.map { |type| [ type, ->(paper) { Oroshi::Documents::Dashboard.for(type, @date, paper: paper) } ] } +
      ORDER_TYPES.map do |type|
        [ type, lambda { |paper|
          Oroshi::Documents::OrderDocument.new(@date.to_s, type, @order.shipping_organization.id, nil, {}, paper: paper)
        } ]
      end +
      INVOICES.map do |layout, format|
        [ "invoice #{layout} #{format}", lambda { |paper|
          Oroshi::Documents::Invoice.new(@date.beginning_of_month, @date.end_of_month,
                                         supplier_organization: @supplier_organization.id.to_s, invoice_format: format,
                                         layout: layout, paper: paper, year_to_date: true)
        } ]
      end +
      [ [ "supply_check", lambda { |paper|
        Oroshi::Documents::SupplyCheck.new(@supply_date.date,
                                           Oroshi::SupplierOrganization.distinct.pluck(:subregion_id).map(&:to_s),
                                           Oroshi::SupplyReceptionTime.pluck(:id), paper: paper)
      } ] ]
  end

  %i[ja en].each do |locale|
    %i[a4 b4].each do |paper|
      test "every document renders in #{locale} on #{paper}" do
        I18n.with_locale(locale) do
          documents.each do |name, build|
            doc = build.call(paper)
            pdf = doc.render

            assert_pdf pdf
            assert_equal paper, doc.paper, name
            assert_equal I18n.t("oroshi.documents.common.text_lang"), doc.data[:labels]["text_lang"], name
          end
        end
      end
    end
  end

  test "english documents contain no Japanese apart from data values" do
    I18n.with_locale(:en) do
      documents.each do |name, build|
        doc = build.call(:a4)
        text = pdf_text(doc.render)

        assert_predicate text.strip, :present?, "#{name}: no text extracted"
        assert_no_japanese_text text, data: doc.data
      rescue Minitest::Assertion => e
        raise e.exception("#{name}: #{e.message}")
      end
    end
  end

  test "english documents use English static text" do
    I18n.with_locale(:en) do
      text = pdf_text(Oroshi::Documents::Dashboard.for("sales", @date).render)
      assert_includes text, "Unit price"
      assert_includes text, "Generated"

      invoice = Oroshi::Documents::Invoice.new(@date.beginning_of_month, @date.end_of_month,
                                               supplier_organization: @supplier_organization.id.to_s)
      assert_includes pdf_text(invoice.render), "Settlement statement"
    end
  end

  test "japanese documents keep the Japanese text" do
    I18n.with_locale(:ja) do
      text = pdf_text(Oroshi::Documents::Dashboard.for("sales", @date).render)
      assert_includes text, "単価"
      assert_match(/\d{4}\s*年\s*\d{2}\s*月\s*\d{2}\s*日/, text)
    end
  end

  test "dates, weekdays and titles follow the locale" do
    date = Date.new(2026, 3, 2)
    I18n.with_locale(:en) do
      doc = Oroshi::Documents::Dashboard.for("sales", date)
      assert_equal "Mon, Mar 2, 2026", doc.data[:meta][:date]
      assert_equal "Price sheet_2026-03-02.pdf", doc.filename("pdf")
    end
    I18n.with_locale(:ja) do
      doc = Oroshi::Documents::Dashboard.for("sales", date)
      assert_equal "2026年03月02日(月)", doc.data[:meta][:date]
      assert_equal "単価記載表_2026-03-02.pdf", doc.filename("pdf")
    end
  end

  test "production request statuses are localized" do
    I18n.with_locale(:en) do
      statuses = Oroshi::Documents::Dashboard.for("production_requests", @date).data[:zones]
                                             .flat_map { |z| z[:products] }.flat_map { |p| p[:rows] }.map { |r| r[:status] }
      assert statuses.all? { |s| %w[Pending In\ progress Completed].include?(s) }, statuses.inspect
    end
  end
end
