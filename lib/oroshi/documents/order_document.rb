# frozen_string_literal: true

module Oroshi
  module Documents
    # Shipping documents for one shipping date:
    #   shipping_chart - 荷物確認用出荷表 (buyers × products matrix)
    #   shipping_list  - まとめた出荷明細表 (every order in one table)
    #   shipping_slips - 卸先用出荷表 (one page per buyer)
    class OrderDocument < Base
      DOCUMENT_TYPES = %w[shipping_chart shipping_list shipping_slips].freeze

      # @param date [String, Date]
      # @param document_type [String] one of DOCUMENT_TYPES
      # @param shipping_organization_id [Integer, String, nil]
      # @param print_empty_buyers [String, nil] "0" = all buyers of the organization,
      #   a buyer category id = buyers of that category, blank = only buyers with orders
      # @param options [Hash] "order_category_ids", "buyer_ids", "shipping_method_ids"
      # @param paper [Symbol, String, nil] :a4 or :b4; defaults per document type
      def initialize(date, document_type, shipping_organization_id, print_empty_buyers, options = {}, paper: nil)
        raise ArgumentError, "Unknown document type: #{document_type}" unless DOCUMENT_TYPES.include?(document_type)

        @document_type = document_type
        @options = (options || {}).to_h.stringify_keys
        @date = date.is_a?(Date) ? date : Time.zone.parse(date.to_s).to_date
        super(paper: paper)
        init_vars(shipping_organization_id, print_empty_buyers)
      end

      private

      def template
        @document_type
      end

      def build_data
        send("#{@document_type}_data")
      end

      def init_vars(shipping_organization_id, print_empty_buyers)
        filter_orders
        group_by_shipping_organization(shipping_organization_id)
        @buyers = if print_empty_buyers == "0"
                    (@shipping_organization&.buyers || Oroshi::Buyer.all).uniq.sort_by(&:associated_system_id)
        elsif print_empty_buyers.to_i.positive?
                    Oroshi::Buyer.joins(:buyer_categories).where(buyer_categories: { id: print_empty_buyers })
                                 .sort_by(&:associated_system_id)
        else
                    Array(@orders).map(&:buyer).uniq.sort_by(&:associated_system_id)
        end
        @products = Oroshi::Product.all.includes(%i[product_variations supply_type])
      end

      def filter_orders
        conditions = { shipping_date: @date }
        conditions[:buyer_id] = @options["buyer_ids"] if @options["buyer_ids"].present?
        conditions[:shipping_method_id] = @options["shipping_method_ids"] if @options["shipping_method_ids"].present?

        @orders = Oroshi::Order.non_template.includes(:buyer, :product, :product_variation, :shipping_method,
                                                      :shipping_organization)

        if @options["order_category_ids"].present?
          @orders = @orders.joins(:order_order_categories)
                           .where(order_order_categories: { order_category_id: @options["order_category_ids"] })
        end

        @orders = @orders.where(conditions).to_a
      end

      def group_by_shipping_organization(shipping_organization_id)
        return if shipping_organization_id.blank?

        @shipping_organization = Oroshi::ShippingOrganization.find(shipping_organization_id)
        @orders = @orders.group_by(&:shipping_organization)[@shipping_organization] || []
      end

      def document_meta(kind)
        meta(kind: kind, title: title_text, subtitle: filter_details.presence, date: doc_date(@date))
      end

      def title_text
        [ @shipping_organization&.name, I18n.t("oroshi.documents.shipping.title") ].compact.join(" ")
      end

      def filter_details
        details = []
        if @options["order_category_ids"].present?
          details << "#{Oroshi::OrderCategory.model_name.human}: " \
                     "#{Oroshi::OrderCategory.where(id: @options['order_category_ids']).pluck(:name).join(', ')}"
        end
        if @options["buyer_ids"].present?
          details << "#{Oroshi::Buyer.model_name.human}: " \
                     "#{Oroshi::Buyer.where(id: @options['buyer_ids']).pluck(:name).join(', ')}"
        end
        if @options["shipping_method_ids"].present?
          details << "#{Oroshi::ShippingMethod.model_name.human}: " \
                     "#{Oroshi::ShippingMethod.where(id: @options['shipping_method_ids']).pluck(:name).join(', ')}"
        end
        details.join(" / ")
      end

      # ── 荷物確認用出荷表 ─────────────────────────────────────────────────────
      def shipping_chart_data
        product_totals = Hash.new(0)
        rows = @buyers.map do |buyer|
          buyer_orders = @orders.select { |order| order.buyer == buyer }
          cells = @products.map do |product|
            product_orders = buyer_orders.select { |order| order.product == product }
            product_totals[product] += product_orders.sum(&:freight_quantity)
            product_orders.group_by(&:product_variation).map do |variation, orders|
              { quantity: number(orders.sum(&:freight_quantity)), variation: variation&.handle }
            end
          end
          { handle: buyer.handle, name: buyer.name, color: color(buyer.color), cells: cells,
            total: number(buyer_orders.sum(&:freight_quantity)) }
        end

        { meta: document_meta(doc_t(:kind)),
          buyer_label: Oroshi::Buyer.model_name.human,
          products: @products.map(&:name),
          rows: rows,
          totals: @products.map { |product| number(product_totals[product]) },
          grand_total: number(product_totals.values.sum) }
      end

      # ── まとめた出荷明細表 ───────────────────────────────────────────────────
      def shipping_list_data
        rows = orders_list.map do |order|
          { buyer: order.buyer.handle, color: color(order.buyer.color), product: order.product.name,
            variation: order.product_variation&.handle, shipping_method: order.shipping_method&.name,
            item_quantity: number(order.item_quantity), freight_quantity: number(order.freight_quantity),
            note: order.note.presence }
        end
        { meta: document_meta(doc_t(:kind)),
          rows: rows,
          totals: { item_quantity: number(orders_list.sum { |o| o.item_quantity.to_f }),
                    freight_quantity: number(orders_list.sum { |o| o.freight_quantity.to_f }) } }
      end

      # ── 卸先用出荷表 ────────────────────────────────────────────────────────
      def shipping_slips_data
        slips = slip_buyers.map do |buyer|
          buyer_orders = orders_list.select { |order| order.buyer == buyer }
          { name: buyer.name, handle: buyer.handle, color: color(buyer.color),
            rows: buyer_orders.map do |order|
              { product: order.product.name, variation: order.product_variation&.handle,
                item_quantity: number(order.item_quantity), freight_quantity: number(order.freight_quantity) }
            end,
            totals: { item_quantity: number(buyer_orders.sum { |o| o.item_quantity.to_f }),
                      freight_quantity: number(buyer_orders.sum { |o| o.freight_quantity.to_f }) } }
        end
        { meta: document_meta(doc_t(:kind)),
          shipping_organization: @shipping_organization&.name,
          slips: slips }
      end

      def slip_buyers
        orders_list.map(&:buyer).uniq
      end

      def orders_list
        @orders_list ||= @orders.sort_by { |order| [ order.buyer.associated_system_id.to_s, order.buyer.handle.to_s, order.product.name.to_s,
                                             order.product_variation&.handle.to_s ] }
      end
    end
  end
end
