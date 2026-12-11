# frozen_string_literal: true

module Oroshi
  module Documents
    # Supply payment statements (支払明細書) for one supplier organization and date range.
    #
    # invoice_format: "organization" (one statement for the organization) or "supplier"
    #   (one statement per supplier with supplies, each with its own page numbering)
    # layout: "standard" (標準版, daily breakdown with subtotals) or "simple" (簡易版,
    #   qualified-invoice style with tax summary)
    class Invoice < Base
      TAX_RATE = 0.08
      LAYOUTS = %w[standard simple].freeze
      FORMATS = %w[organization supplier].freeze

      # @param year_to_date [Boolean] add a year-to-date summary (年初来集計) to each
      #   supplier statement in the standard layout
      def initialize(start_date, end_date, supplier_organization: "1", invoice_format: "organization",
                     layout: "simple", password: nil, invoice_date: nil, paper: nil, year_to_date: false)
        @date_range = start_date.to_date..end_date.to_date
        @supplier_organization = Oroshi::SupplierOrganization.find(supplier_organization)
        @invoice_format = FORMATS.include?(invoice_format.to_s) ? invoice_format.to_s : "organization"
        @layout = LAYOUTS.include?(layout.to_s) ? layout.to_s : "simple"
        @password = password
        @invoice_date = invoice_date
        @year_to_date = year_to_date
        super(paper: paper)
      end

      def render
        @render ||= Oroshi::PdfEncryptor.encrypt(super, @password)
      end

      private

      def template
        "invoice"
      end

      def build_data
        { meta: meta(kind: doc_t(:kind), title: doc_t(:title, name: @supplier_organization.entity_name),
                     subtitle: period_label, date: invoice_date_label),
          layout: @layout,
          tax_rate_label: "#{(TAX_RATE * 100).round}%",
          organization: organization_info,
          sections: sections }
      end

      # ── Queries ───────────────────────────────────────────────────────────────
      def supply_dates
        @supply_dates ||= Oroshi::SupplyDate.where(date: @date_range).order(:date).to_a
      end

      def supplies
        @supplies ||= Oroshi::Supply.joins(:supply_date, :supplier)
                                    .where(supply_date: supply_dates,
                                           supplier: { supplier_organization_id: @supplier_organization.id })
                                    .where.not(quantity: 0)
                                    .includes(:supply_date, :supplier, supply_type_variation: :supply_type)
                                    .to_a
      end

      def suppliers
        supplies.map(&:supplier).uniq.sort_by(&:supplier_number)
      end

      # ── Sections ──────────────────────────────────────────────────────────────
      def sections
        case @invoice_format
        when "organization"
          [ section_for(supplies, receiver: organization_receiver, title: @supplier_organization.entity_name) ]
        else
          suppliers.map do |supplier|
            section = section_for(supplies.select { |supply| supply.supplier == supplier },
                                  receiver: supplier_receiver(supplier),
                                  title: doc_t(:supplier_title, number: supplier.supplier_number,
                                                           name: supplier.company_name))
            section[:year_to_date] = year_to_date_for(supplier) if @year_to_date && @layout == "standard"
            section
          end
        end.select { |section| section[:days].any? }
      end

      def section_for(section_supplies, receiver:, title:)
        subtotals = daily_subtotals(section_supplies)
        days = subtotals.map { |date, variations| day_data(date, variations) }
        subtotal = days.sum { |day| day[:total] }
        tax = layout_tax(days, subtotal)
        { title: title, receiver: receiver, days: days,
          rows: simple_rows(subtotals),
          variation_totals: variation_totals(section_supplies),
          subtotal: subtotal.round, tax: tax.round, total: (subtotal + tax).round }
      end

      # The standard layout sums the tax of each day, the simple layout taxes the period total.
      def layout_tax(days, subtotal)
        @layout == "standard" ? days.sum { |day| day[:tax_exact] } : subtotal * TAX_RATE
      end

      # { date => { supply_type_variation => { price => volume } } }, ordered by date and
      # by supply type / variation position.
      def daily_subtotals(section_supplies)
        sorted = section_supplies.sort_by do |supply|
          variation = supply.supply_type_variation
          [ supply.supply_date.date, variation.supply_type.position.to_i, variation.position.to_i, variation.id ]
        end
        sorted.each_with_object({}) do |supply, memo|
          by_variation = (memo[supply.supply_date.date] ||= {})
          by_price = (by_variation[supply.supply_type_variation] ||= Hash.new(0))
          by_price[supply.price] += supply.quantity
        end
      end

      def day_data(date, variations)
        lines = variations.flat_map do |variation, prices|
          prices.map do |price, volume|
            { variation: variation.to_s, units: variation.units, volume: number(volume), price: number(price),
              amount: (price * volume).round }
          end
        end
        total = variations.values.sum { |prices| prices.sum { |price, volume| price * volume } }
        { date: doc_date(date, format: :short), weekday: weekday(date), lines: lines,
          total: total.round, tax: (total * TAX_RATE).round, tax_exact: total * TAX_RATE,
          subtotals: variations.map do |variation, prices|
            { variation: variation.to_s, units: variation.units, volume: number(prices.values.sum),
              amount: prices.sum { |price, volume| price * volume }.round }
          end }
      end

      def simple_rows(subtotals)
        subtotals.flat_map do |date, variations|
          variations.sort_by { |variation, _| variation.id }.flat_map do |variation, prices|
            prices.sort.map do |price, volume|
              { date: doc_date(date, format: :short), variation: variation.to_s, units: variation.units,
                volume: number(volume), price: number(price), amount: (price * volume).round }
            end
          end
        end
      end

      def variation_totals(section_supplies)
        section_supplies.group_by(&:supply_type_variation)
                        .sort_by { |variation, _| [ variation.supply_type.position.to_i, variation.position.to_i ] }
                        .map do |variation, list|
          { variation: variation.to_s, units: variation.units, volume: number(list.sum(&:quantity)),
            amount: list.sum { |supply| supply.price * supply.quantity }.round }
        end
      end

      # ── Year to date (年初来) ─────────────────────────────────────────────────
      def year_to_date_for(supplier)
        range = @date_range.last.beginning_of_year..@date_range.last
        prior_range = (range.first - 1.year)..(range.last - 1.year)
        current = ytd_totals(supplier, range)
        prior = ytd_totals(supplier, prior_range)
        rows = current.map do |variation, values|
          before = prior[variation] || { volume: 0, amount: 0 }
          { variation: variation.to_s, units: variation.units,
            volume: number(values[:volume]), prior_volume: number(before[:volume]),
            average_price: average(values), prior_average_price: average(before),
            amount: values[:amount].round, prior_amount: before[:amount].round }
        end
        { period: doc_period(range.first, range.last),
          prior_period: doc_period(prior_range.first, prior_range.last), rows: rows }
      end

      def ytd_totals(supplier, range)
        Oroshi::Supply.joins(:supply_date).where(supplier: supplier, supply_date: { date: range })
                      .where.not(quantity: 0).includes(supply_type_variation: :supply_type).to_a
                      .group_by(&:supply_type_variation)
                      .sort_by { |variation, _| [ variation.supply_type.position.to_i, variation.position.to_i ] }
                      .to_h
                      .transform_values do |list|
          { volume: list.sum(&:quantity), amount: list.sum { |supply| supply.price * supply.quantity } }
        end
      end

      def average(values)
        values[:volume].to_f.positive? ? (values[:amount] / values[:volume]).round : 0
      end

      # ── Parties ───────────────────────────────────────────────────────────────
      def organization_info
        address = @supplier_organization.address
        { name: @supplier_organization.entity_name,
          postal_code: address&.postal_code, address: address&.invoice_line,
          phone: @supplier_organization.phone, fax: @supplier_organization.fax }.compact
      end

      def organization_receiver
        { name: @supplier_organization.invoice_name.presence || @supplier_organization.entity_name,
          honorific: @supplier_organization.honorific_title.presence || doc_t(:honorific).presence,
          invoice_number: @supplier_organization.invoice_number, number: nil }
      end

      def supplier_receiver(supplier)
        { name: supplier.invoice_name.presence || supplier.company_name,
          honorific: supplier.honorific_title.presence || doc_t(:honorific).presence,
          invoice_number: supplier.invoice_number, number: supplier.circled_number }
      end

      # ── Labels ────────────────────────────────────────────────────────────────
      def period_label
        return doc_period(@date_range.first, @date_range.last) if supply_dates.empty?

        doc_period(supply_dates.first.date, supply_dates.last.date)
      end

      def invoice_date_label
        date = @invoice_date || supply_dates.last&.date || @date_range.last
        doc_date(date)
      end

      def weekday(date)
        I18n.l(date, format: doc_format(:weekday))
      end
    end
  end
end
