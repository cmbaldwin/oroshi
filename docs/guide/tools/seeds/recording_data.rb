# frozen_string_literal: true

# Extra demo data for recording the user-guide videos.
#
# Run from the HOST app (e.g. oroshi-moab) after its normal demo seeds:
#
#   bin/rails runner /path/to/oroshi/docs/guide/tools/seeds/recording_data.rb
#
# Adds, idempotently:
#   - a NON-demo admin used by the recorder (no demo banner), onboarding completed
#     (GUIDE_EMAIL / GUIDE_USERNAME / GUIDE_PASSWORD, defaults below — local only);
#   - priced orders for every buyer from 14 days ago to 7 days ahead, so the
#     dashboards, sales/revenue tabs, 概況 and 注文明細 have something to show;
#   - two order templates, the payment adjustment types, and payment receipts
#     that settle the older shipped orders (newer ones stay outstanding).
# Dates are relative to today, so re-run it on recording day.

email = ENV.fetch("GUIDE_EMAIL", "guide@example.com")
user = User.find_or_initialize_by(email: email)
user.assign_attributes(username: ENV.fetch("GUIDE_USERNAME", "guide"), role: :admin)
user.approved = true if user.respond_to?(:approved=)
user.confirmed_at ||= Time.current if user.respond_to?(:confirmed_at=)
if user.new_record? || ENV["GUIDE_PASSWORD"]
  user.password = user.password_confirmation = ENV.fetch("GUIDE_PASSWORD", "guide-recording-1")
end
user.save!
if user.respond_to?(:onboarding_progress)
  progress = user.onboarding_progress || user.build_onboarding_progress
  progress.completed_at ||= Time.current
  progress.save!
end
puts "✓ recording user #{user.email} (#{user.role})"

today = Date.current
rng = Random.new(2026)
buyers = Oroshi::Buyer.where(active: true).order(:id).to_a
variations = Oroshi::ProductVariation.where(active: true).includes(:product).order(:id).to_a
categories = Oroshi::OrderCategory.order(:id).to_a
abort "Run the host app's demo seeds first (no buyers/products)." if buyers.empty? || variations.empty?

# By seeding order (salmon 1kg, 500g, tuna, vegetables, soy sauce, miso): names and handles get translated.
prices = Oroshi::ProductVariation.order(:id).ids.zip([ 2400, 1300, 980, 650, 520, 780 ].cycle).to_h

build_order = lambda do |buyer, variation, date, boxes, status|
  receptacle = variation.default_shipping_receptacle || Oroshi::ShippingReceptacle.first
  per_box = [ variation.find_per_box_quantity.to_i, 1 ].max rescue 10
  Oroshi::Order.new(
    buyer: buyer, product_variation: variation, shipping_receptacle: receptacle,
    shipping_method: buyer.shipping_methods.first,
    item_quantity: boxes * per_box, receptacle_quantity: boxes, freight_quantity: [ (boxes / 6.0).ceil, 1 ].max,
    shipping_date: date, arrival_date: date + 1,
    manufacture_date: date - 1, expiration_date: date - 1 + [ variation.shelf_life.to_i, 2 ].max,
    sale_price_per_item: prices.fetch(variation.id) + rng.rand(-2..2) * 20,
    adjustment: 0, status: status
  )
end

created = 0
Oroshi::Order.suppressing_turbo_broadcasts do
  ((today - 14)..(today + 7)).each do |date|
    next if date.sunday?
    next if Oroshi::Order.non_template.where(shipping_date: date).count >= 3

    status = if date < today then :shipped elsif date <= today + 1 then :confirmed else :estimate end
    buyers.each do |buyer|
      variations.sample(rng.rand(1..3), random: rng).each do |variation|
        order = build_order.(buyer, variation, date, rng.rand(2..9), status)
        next unless order.buyer.shipping_methods.any? && order.save

        order.order_category_ids = [ categories[rng.rand < 0.8 ? 0 : rng.rand(1...categories.size)].id ] if categories.any?
        created += 1
      end
    end
  end

  # Price the host seeds' sample orders that were inserted without a sale price
  Oroshi::Order.non_template.where(sale_price_per_item: 0).find_each do |order|
    order.update_columns(sale_price_per_item: prices.fetch(order.product_variation_id))
  end

  # Order templates (注文テンプレート)
  [ [ buyers[0], variations[0], "週次サーモン（築地）" ], [ buyers[1 % buyers.size], variations[2 % variations.size], "マグロ定期便" ] ]
    .each do |buyer, variation, identifier|
      next if Oroshi::OrderTemplate.exists?(identifier: identifier)

      order = build_order.(buyer, variation, today, 4, :estimate)
      order.save!
      Oroshi::OrderTemplate.create!(order: order, identifier: identifier, notes: "")
    end
end
# Packaging (商品包装), shown in the materials tour
{ "真空パック袋" => 12, "発泡トレー" => 18, "ラベルシール" => 4 }.each do |name, cost|
  Oroshi::Packaging.find_or_create_by!(name: name) { |packaging| packaging.cost = cost }
end

puts "✓ #{created} orders added (#{Oroshi::Order.non_template.count} total), #{Oroshi::OrderTemplate.count} templates"

%w[値引き 振込手数料 相殺 返品 その他].each do |name|
  Oroshi::PaymentReceiptAdjustmentType.find_or_create_by!(name: name) { |t| t.active = true }
end

# Payment receipts: settle shipped orders older than a week, one receipt per buyer
buyers.each do |buyer|
  orders = Oroshi::Order.non_template.payment_orphans
                        .where(buyer: buyer, status: :shipped, shipping_date: ..(today - 8)).to_a
  next if orders.empty?

  total = orders.sum { |o| o.sale_price_per_item * o.item_quantity }.round
  receipt = Oroshi::PaymentReceipt.create!(
    buyer: buyer, total: total, deposit_total: total, issue_date: today - 7,
    deadline_date: today - 8, deposit_date: today - 3, note: ""
  )
  Oroshi::Order.where(id: orders.map(&:id)).update_all(payment_receipt_id: receipt.id)
end
puts "✓ #{Oroshi::PaymentReceipt.count} payment receipts, " \
     "#{Oroshi::Order.non_template.payment_orphans.where(status: :shipped).count} shipped orders still unpaid"
