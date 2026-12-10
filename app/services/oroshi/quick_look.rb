# frozen_string_literal: true

module Oroshi
  # Aggregates for the 概況 (overview) page. Every figure is a single
  # grouped SQL query (no per-record loading).
  class QuickLook
    REVENUE_SQL = "oroshi_orders.sale_price_per_item * oroshi_orders.item_quantity"
    BUYER_ROWS = 6
    Buyer = Struct.new(:name, :color, :orders, :items, keyword_init: true)
    SupplyLine = Struct.new(:name, :units, :quantity, keyword_init: true)

    attr_reader :date

    def initialize(date: Time.zone.today)
      @date = date
    end

    def orders_scope
      Oroshi::Order.non_template.where(shipping_date: date)
    end

    def status_counts
      @status_counts ||= begin
        @raw_status_counts = orders_scope.group(:status).count
        Oroshi::Order.statuses.to_h { |name, value| [ name, @raw_status_counts[name] || @raw_status_counts[value] || 0 ] }
      end
    end

    # Includes orders with no status set
    def order_count
      status_counts
      @raw_status_counts.values.sum
    end
    def shipped_count = status_counts["shipped"]
    def shipped_ratio = order_count.zero? ? 0 : (shipped_count * 100.0 / order_count).round

    def revenue
      @revenue ||= orders_scope.sum(Arel.sql(REVENUE_SQL)).to_f
    end

    # [rows (top BUYER_ROWS), others Buyer or nil]
    def buyers
      @buyers ||= begin
        rows = orders_scope.joins(:buyer)
                           .group("oroshi_buyers.id", "oroshi_buyers.name", "oroshi_buyers.color")
                           .order(Arel.sql("COUNT(oroshi_orders.id) DESC, oroshi_buyers.name"))
                           .pluck("oroshi_buyers.name", "oroshi_buyers.color",
                                  Arel.sql("COUNT(oroshi_orders.id)"), Arel.sql("SUM(oroshi_orders.item_quantity)"))
                           .map { |n, c, o, i| Buyer.new(name: n, color: c, orders: o, items: i.to_i) }
        rest = rows.drop(BUYER_ROWS)
        others = rest.any? ? Buyer.new(orders: rest.sum(&:orders), items: rest.sum(&:items)) : nil
        [ rows.first(BUYER_ROWS), others ]
      end
    end

    def revenue_range = (date - 7)..(date + 7)

    # { Date => revenue } for every day in revenue_range
    def revenue_series
      @revenue_series ||= begin
        sums = Oroshi::Order.non_template.where(shipping_date: revenue_range)
                            .group(:shipping_date).sum(Arel.sql(REVENUE_SQL))
        revenue_range.to_h { |d| [ d, sums[d].to_f ] }
      end
    end

    def supply_range = (date - 13)..date

    # Rows of [date, supply_type_id, name, units, quantity] for the last 14 days
    def supply_rows
      @supply_rows ||= Oroshi::Supply.joins(:supply_date, supply_type_variation: :supply_type)
                                     .where(oroshi_supply_dates: { date: supply_range })
                                     .group("oroshi_supply_dates.date", "oroshi_supply_types.id",
                                            "oroshi_supply_types.name", "oroshi_supply_types.units")
                                     .pluck("oroshi_supply_dates.date", "oroshi_supply_types.id",
                                            "oroshi_supply_types.name", "oroshi_supply_types.units",
                                            Arel.sql("SUM(oroshi_supplies.quantity)"))
    end

    def supply_today
      supply_rows.select { |r| r[0] == date && r[4].to_f.positive? }
                 .map { |_, _, name, units, qty| SupplyLine.new(name: name, units: units, quantity: qty.to_f) }
                 .sort_by { |l| -l.quantity }
    end

    # Chart the supply type with the largest 14-day volume (units differ per type).
    def primary_supply_type
      @primary_supply_type ||= supply_rows.group_by { |r| r[1] }
                                          .max_by { |_, rs| rs.sum { |r| r[4].to_f } }
                                          &.then { |_, rs| { name: rs.first[2], units: rs.first[3], id: rs.first[1] } }
    end

    def supply_series
      return {} unless primary_supply_type

      sums = supply_rows.select { |r| r[1] == primary_supply_type[:id] }.to_h { |r| [ r[0], r[4].to_f ] }
      supply_range.to_h { |d| [ d, sums[d] || 0.0 ] }
    end

    def empty?
      order_count.zero? && supply_rows.empty? && revenue_series.values.all?(&:zero?)
    end
  end
end
