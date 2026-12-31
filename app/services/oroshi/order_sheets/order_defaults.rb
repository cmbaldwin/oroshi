# frozen_string_literal: true

# What a sheet does not say about an order (method, dates, price...), taken from the
# newest order template for that buyer and variation, then their newest real order,
# then the variation and buyer settings. An operator's override on the row wins.
class Oroshi::OrderSheets::OrderDefaults
  PRELOAD = %i[product_inventory order_categories shipping_method shipping_receptacle].freeze

  # Two queries (plus preloads) for all rows. Rows need a buyer and a variation.
  def initialize(rows)
    pairs = { buyer_id: rows.map(&:buyer_id).uniq, product_variation_id: rows.map(&:product_variation_id).uniq }
    @templates = newest_templates(pairs)
    @last_orders = newest_orders(pairs)
  end

  def for(row)
    pair = [ row.buyer_id, row.product_variation_id ]
    Fill.new(row.buyer, row.product_variation, row.overrides, @templates[pair], @last_orders[pair])
  end

  private

  def newest_templates(pairs)
    Oroshi::OrderTemplate.unscoped.joins(:order).where(oroshi_orders: pairs).order(:id).preload(order: PRELOAD)
                         .to_h { |template| [ pair_of(template.order), template.order ] }
  end

  def newest_orders(pairs)
    ranked = Oroshi::Order.non_template.where(pairs).where.not(shipping_date: nil).select(
      "id, ROW_NUMBER() OVER (PARTITION BY buyer_id, product_variation_id ORDER BY shipping_date DESC, id DESC) AS place"
    )
    newest = Oroshi::Order.unscoped.from(ranked, :ranked).where("ranked.place = 1").select("ranked.id")
    Oroshi::Order.where(id: newest).preload(PRELOAD).index_by { |order| pair_of(order) }
  end

  def pair_of(order) = [ order.buyer_id, order.product_variation_id ]

  # The values for one buyer and variation; nil where nobody knows (Plan blocks on those).
  Fill = Struct.new(:buyer, :variation, :overrides, :template, :last_order) do
    def source
      return :template if template

      last_order ? :last_order : :defaults
    end

    def shipping_receptacle
      id = overrides["shipping_receptacle_id"]
      return Oroshi::ShippingReceptacle.find_by(id: id) if id

      known(&:shipping_receptacle) || variation.default_shipping_receptacle
    end

    # Only methods that are active and linked to the buyer, whoever chose them.
    def shipping_method
      usable = buyer.shipping_methods.select(&:active)
      id = overrides["shipping_method_id"]
      return usable.find { |method| method.id == id.to_i } if id

      known { |order| usable.find { |method| method.id == order.shipping_method_id } } || (usable.first if usable.one?)
    end

    def arrival_date(shipping_date)
      shipping_date + (known { |order| gap(order.shipping_date, order.arrival_date) } || 1)
    end

    def manufacture_date(shipping_date)
      shipping_date + (known { |order| gap(order.shipping_date, order.manufacture_date) } || 0)
    end

    def expiration_date(shipping_date)
      return overrides["expiration_date"].to_date if overrides["expiration_date"]

      days = known { |order| gap(order.manufacture_date, order.expiration_date) } || variation.shelf_life
      manufacture_date(shipping_date) + days if days
    end

    # A price of 0 means "not filled in yet", so it does not hide a known one.
    def sale_price_per_item
      return overrides["sale_price_per_item"].to_f if overrides["sale_price_per_item"]

      known { |order| order.sale_price_per_item if order.sale_price_per_item.to_f.positive? } || 0
    end

    def add_buyer_optional_cost = !!past&.add_buyer_optional_cost

    # An order that shared another order's box says nothing about one that ships alone.
    def bundled_shipping_receptacle(bundled:)
      !!past&.bundled_shipping_receptacle && (bundled || past.bundled_with_order_id.nil?)
    end

    def order_categories = past ? past.order_categories.to_a : []

    private

    def past = template || last_order

    # The template's value, else the last order's.
    def known
      [ template, last_order ].compact.each { |order| (value = yield(order)) && (return value) }
      nil
    end

    def gap(from, to) = from && to && (to - from).to_i
  end
end
