# frozen_string_literal: true

# Puts the demo data back the way the tours expect it. Run from the HOST app after
# recording_data.rb, and again before every new recording pass:
#
#   bin/rails runner /path/to/oroshi/docs/guide/tools/seeds/recording_reset.rb
#
# Removes what earlier tour runs added (orders, a payment receipt, draft layouts, a
# reading rule) and re-creates the order sheets, so one sheet dated tomorrow is waiting
# for review. The sheets come from the host's db/seeds/05_order_sheets.rb (oroshi-moab);
# a host without that file needs its own seeded sheet for the scanning tour.
# Local demo data only: it deletes records.

abort "Demo data only; not for production." if Rails.env.production?

today = Date.current

Oroshi::Order.suppressing_turbo_broadcasts do
  # order-sheet-scanning: the demo sheets and the orders they created
  Oroshi::OrderSheetScan.find_each do |scan|
    next unless scan.file.attached? && scan.file.filename.to_s.match?(/\Aorder-sheet-\d{4}-\d\d-\d\d\.jpg\z/)

    created = scan.confirm_snapshot.select { |entry| entry["action"] == "create" }.pluck("order_id")
    scan.destroy!
    Oroshi::Order.where(id: created).destroy_all
  end

  # creating-orders and order-templates: orders added after the recording seed
  seeded_at = Oroshi::OrderTemplate.minimum(:created_at)
  if seeded_at
    later = Oroshi::Order.non_template.where(created_at: (seeded_at + 1.minute).., shipping_date: (today + 2)..(today + 7))
    later.where(receptacle_quantity: 4).or(later.where(item_quantity: 60, sale_price_per_item: 980)).destroy_all
  end
end

# payments: the receipt the tour registers
Oroshi::PaymentReceipt.where(total: 120_000).find_each do |receipt|
  Oroshi::Order.where(payment_receipt_id: receipt.id).update_all(payment_receipt_id: nil)
  receipt.destroy!
end

# order-sheet-layouts and order-sheet-rules
Oroshi::OrderSheetRule.where(title: [ "「アーさん」は港町鮮魚店", "“Aa-san” means the harbour fish shop" ]).destroy_all
Oroshi::OrderSheetLayout.where(active: false, name: "日次注文票").reject(&:locked?).each(&:destroy!)

sheets = Rails.root.join("db/seeds/05_order_sheets.rb")
if sheets.exist?
  load sheets.to_s
else
  puts "! #{sheets} not found: seed a sheet waiting for review yourself"
end

puts "✓ reset: #{Oroshi::OrderSheetScan.ready_for_review.count} sheet(s) waiting for review"
