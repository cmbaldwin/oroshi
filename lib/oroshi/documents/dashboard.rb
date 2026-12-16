# frozen_string_literal: true

require "csv"

module Oroshi
  module Documents
    # Printable versions of the orders dashboard tabs (供給量, 製造表, 単価記載, 収入・計算).
    # Every type renders a Typst PDF and the same rows as CSV:
    #
    #   doc = Oroshi::Documents::Dashboard.for("revenue", date, paper: "b4", options: { "buyer_ids" => [1] })
    #   doc.render  # => PDF bytes
    #   doc.to_csv  # => BOM-prefixed CSV string
    class Dashboard < Base
      TYPES = {
        "supply_volumes" => "SupplyVolumes",
        "production_manufacture" => "ProductionMatrix",
        "production_shipping" => "ProductionMatrix",
        "production_requests" => "ProductionRequests",
        "production_inventory" => "ProductionInventory",
        "sales" => "Sales",
        "revenue" => "Revenue"
      }.freeze

      FILTER_KEYS = %w[buyer_ids shipping_method_ids order_category_ids buyer_category_ids].freeze

      attr_reader :document_type, :date

      def self.for(document_type, date, paper: nil, options: {})
        klass = TYPES.fetch(document_type.to_s) { raise ArgumentError, "Unknown document type: #{document_type}" }
        const_get(klass).new(document_type.to_s, date, paper: paper, options: options)
      end

      def initialize(document_type, date, paper: nil, options: {})
        @document_type = document_type
        @date = date.is_a?(Date) ? date : Time.zone.parse(date.to_s).to_date
        @options = (options || {}).to_h.stringify_keys
        super(paper: paper)
      end

      def to_csv
        csv = ::CSV.generate do |out|
          csv_tables.each_with_index do |(header, rows), index|
            out << [] if index.positive?
            out << header
            rows.each { |row| out << row }
          end
        end
        "﻿#{csv}"
      end

      def filename(extension)
        "#{title}_#{@date}.#{extension}"
      end

      def title
        I18n.t("oroshi.orders.documents.#{@document_type}")
      end

      private

      def document_key
        @document_type
      end

      # [[header, rows], ...] — one or more tables, separated by a blank line in the CSV.
      def csv_tables
        raise NotImplementedError
      end

      def document_meta(kind, subtitle: nil)
        meta(kind: kind, title: title, subtitle: subtitle.presence || filter_details.presence, date: doc_date(@date))
      end

      def short_date(date)
        I18n.l(date, format: doc_format(:day))
      end

      def plain(text)
        text.to_s.gsub(%r{<br\s*/?>}, " ").squish
      end

      # Orders of the day, narrowed by the dashboard filter params (as on the revenue tab).
      def filtered_orders(scope)
        ids = ->(key) { Array(@options[key]).reject(&:blank?) }
        scope = scope.where(buyer_id: ids["buyer_ids"]) if ids["buyer_ids"].any?
        scope = scope.where(shipping_method_id: ids["shipping_method_ids"]) if ids["shipping_method_ids"].any?
        if ids["order_category_ids"].any?
          scope = scope.joins(:order_categories).where(oroshi_order_categories: { id: ids["order_category_ids"] })
        end
        if ids["buyer_category_ids"].any?
          scope = scope.joins(buyer: :buyer_categories).where(oroshi_buyer_categories: { id: ids["buyer_category_ids"] })
        end
        scope.distinct
      end

      def filter_details
        { "buyer_ids" => Oroshi::Buyer, "shipping_method_ids" => Oroshi::ShippingMethod,
          "order_category_ids" => Oroshi::OrderCategory, "buyer_category_ids" => Oroshi::BuyerCategory }
          .filter_map do |key, model|
            ids = Array(@options[key]).reject(&:blank?)
            next if ids.empty?

            "#{model.model_name.human}: #{model.where(id: ids).pluck(:name).join(', ')}"
          end.join(" / ")
      end

      def csv_header(key)
        Oroshi::OrderDashboardCsv.header(key)
      end

      def yen(value)
        value.to_f.round
      end
    end
  end
end
