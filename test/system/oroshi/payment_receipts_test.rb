# frozen_string_literal: true

require "application_system_test_case"

# 入金 (payments): record a deposit for a buyer, match orders, add an adjustment,
# then edit it from the search tab.
class OroshiPaymentReceiptsTest < ApplicationSystemTestCase
  include JavaScriptTest

  setup do
    @admin = create(:user, :admin)
    create(:onboarding_progress, :completed, user: @admin)
    login_as(@admin, scope: :user)
    @buyer = create(:oroshi_buyer)
    @early = create(:oroshi_order, buyer: @buyer, shipping_date: Time.zone.today - 10)
    @late = create(:oroshi_order, buyer: @buyer, shipping_date: Time.zone.today - 1)
    @type = create(:oroshi_payment_receipt_adjustment_type, name: "振込手数料")
  end

  test "quick entry: match orders by closing date, adjust, save, then edit from search" do
    visit oroshi_payment_receipts_path
    within("turbo-frame#buyer_payment_entry") do
      assert_selector ".buyer-name", text: @buyer.name, wait: 10
      # 締日 selects orders shipped on or before the date
      page.execute_script(<<~JS, (Time.zone.today - 5).iso8601)
        const input = document.querySelector("input[name='payment_receipt[deadline_date]']");
        input._flatpickr.setDate(arguments[0], true);
      JS
      selected = all("select[name='payment_receipt[order_ids][]'] option", visible: :all).select(&:selected?).map(&:value)
      assert_equal [ @early.id.to_s ], selected

      fill_in "payment_receipt[total]", with: "10000"
      click_on I18n.t("oroshi.payment_receipts.form.add_adjustment", locale: :ja)
      find("input[name$='[amount]']").fill_in(with: "440")
      assert_equal "9560", find("input[name='payment_receipt[deposit_total]']").value
      click_on I18n.t("oroshi.payment_receipts.form.remove_adjustment", locale: :ja)
      assert_equal "10000", find("input[name='payment_receipt[deposit_total]']").value
      click_on I18n.t("oroshi.payment_receipts.form.add_adjustment", locale: :ja)
      find("input[name$='[amount]']:not([value='0'])", visible: true).fill_in(with: "440")
      find("input[type=submit]").click
      assert_selector ".alert-success", wait: 10
    end

    receipt = Oroshi::PaymentReceipt.unscoped.last
    assert_equal [ @early.id ], receipt.orders.pluck(:id)
    assert_equal 9560, receipt.deposit_total.to_i

    click_on I18n.t("oroshi.payment_receipts.index.search", locale: :ja)
    within("turbo-frame#payment_receipts_dashboard") do
      find("##{ActionView::RecordIdentifier.dom_id(receipt)}", wait: 10).click_on(I18n.t("common.buttons.edit", locale: :ja))
      fill_in "payment_receipt[note]", with: "確認済み"
      find("input[type=submit]").click
      assert_selector ".alert-success", wait: 10
    end
    assert_equal "確認済み", receipt.reload.note
    assert_equal [ @early.id ], receipt.orders.pluck(:id)
  end
end
