# frozen_string_literal: true

module Oroshi
  module Documents
    # Base class for Typst-rendered documents. Subclasses gather data in plain Ruby
    # hashes and name the Typst template that lays them out.
    #
    #   doc = Oroshi::Documents::OrderDocument.new(...)
    #   doc.render # => PDF bytes
    class Base
      # Document type => default paper size and orientation.
      DEFAULTS = {
        "shipping_chart" => { paper: :b4, orientation: :landscape },
        "shipping_list" => { paper: :b4, orientation: :landscape },
        "shipping_slips" => { paper: :a4, orientation: :portrait },
        "invoice" => { paper: :a4, orientation: :portrait },
        "supply_check" => { paper: :a4, orientation: :portrait },
        "order_sheet" => { paper: :a4, orientation: :landscape },
        # Orders dashboard documents (Oroshi::Documents::Dashboard)
        "supply_volumes" => { paper: :a4, orientation: :portrait },
        "production_manufacture" => { paper: :b4, orientation: :landscape },
        "production_shipping" => { paper: :b4, orientation: :landscape },
        "production_requests" => { paper: :a4, orientation: :portrait },
        "production_inventory" => { paper: :a4, orientation: :portrait },
        "sales" => { paper: :a4, orientation: :portrait },
        "revenue" => { paper: :a4, orientation: :landscape }
      }.freeze

      attr_reader :paper

      def self.default_paper(document_type)
        DEFAULTS.fetch(document_type.to_s, DEFAULTS["invoice"])[:paper]
      end

      def initialize(paper: nil)
        @paper = Oroshi::TypstRenderer.normalize_paper(paper, default: defaults[:paper])
      end

      def render
        @render ||= Oroshi::TypstRenderer.render(template, data: data, paper: paper, orientation: orientation)
      end

      def data
        @data ||= with_document_place_names { build_data }.merge(labels: document_labels)
      end

      # Static template text (headings, column names) in the current locale. Templates
      # read it through `lbl(key, fallback)` in theme.typ.
      def document_labels
        common = I18n.t("oroshi.documents.common", default: {})
        specific = I18n.t("oroshi.documents.#{template}", default: {})
        common.merge(specific).deep_stringify_keys
      end

      def orientation
        defaults[:orientation]
      end

      private

      def template
        raise NotImplementedError
      end

      # Key into DEFAULTS; one template may serve several document types.
      def document_key
        template
      end

      def defaults
        DEFAULTS.fetch(document_key)
      end

      def build_data
        raise NotImplementedError
      end

      def meta(kind:, title:, subtitle: nil, date: nil)
        { kind:, title:, subtitle:, date:, company: company_info,
          generated_at: I18n.l(Time.zone.now, format: doc_format(:generated)) }
      end

      def company_info
        @company_info ||= begin
          settings = Setting.find_by(name: "oroshi_company_settings")&.settings || {}
          settings.slice("name", "postal_code", "address", "phone", "fax", "mail", "web", "invoice_number")
                  .transform_values(&:presence).compact
        end
      end

      # Carmen (countries/prefectures) is localized globally; render place names in the
      # document's locale.
      def with_document_place_names
        previous = Carmen.i18n_backend.locale
        Carmen.i18n_backend.locale = I18n.locale
        yield
      ensure
        Carmen.i18n_backend.locale = previous
      end

      # Date in the current locale using the document formats (oroshi.documents.formats).
      def doc_date(date, format: :long)
        I18n.l(date.to_date, format: doc_format(format))
      end

      def doc_format(name)
        I18n.t("oroshi.documents.formats.#{name}")
      end

      def doc_period(from, to)
        I18n.t("oroshi.documents.formats.period", from: doc_date(from), to: doc_date(to))
      end

      # Static text owned by one document (oroshi.documents.<template>.<key>).
      def doc_t(key, **options)
        I18n.t("oroshi.documents.#{template}.#{key}", **options)
      end

      def color(value)
        value.to_s.match?(/\A#\h{6}\z/) ? value : nil
      end

      # Keep integers integral and round floats, so JSON stays tidy.
      def number(value)
        return nil if value.nil?

        value = value.to_f.round(2)
        (value % 1).zero? ? value.to_i : value
      end
    end
  end
end
