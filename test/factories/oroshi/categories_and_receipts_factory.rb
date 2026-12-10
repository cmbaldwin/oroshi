# frozen_string_literal: true

FactoryBot.define do
  factory :oroshi_order_category, class: "Oroshi::OrderCategory" do
    sequence(:name) { |n| "注文カテゴリー#{n}" }
    color { "#336699" }
  end

  factory :oroshi_buyer_category, class: "Oroshi::BuyerCategory" do
    sequence(:name) { |n| "取引先カテゴリー#{n}" }
    sequence(:symbol) { |n| "C#{n}" }
    color { "#993366" }
  end

  factory :oroshi_payment_receipt_adjustment_type, class: "Oroshi::PaymentReceiptAdjustmentType" do
    sequence(:name) { |n| "調整#{n}" }
  end

  factory :oroshi_payment_receipt, class: "Oroshi::PaymentReceipt" do
    association :buyer, factory: :oroshi_buyer
    total { 1000 }
    deposit_total { 1000 }
    deposit_date { Time.zone.today }
    deadline_date { Time.zone.today }
    issue_date { Time.zone.today }
  end
end
