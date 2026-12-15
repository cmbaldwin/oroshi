# frozen_string_literal: true

require "test_helper"

class Oroshi::PaymentReceiptAdjustmentTypesControllerTest < ActionDispatch::IntegrationTest
  setup do
    sign_in create(:user, :admin)
  end

  test "create with invalid params re-renders the form with errors" do
    post oroshi_payment_receipt_adjustment_types_path, params: { payment_receipt_adjustment_type: { name: "" } }
    assert_response :unprocessable_entity
    assert_select "#error_explanation"
  end

  test "update can deactivate a type" do
    type = create(:oroshi_payment_receipt_adjustment_type)
    patch oroshi_payment_receipt_adjustment_type_path(type),
          params: { payment_receipt_adjustment_type: { name: type.name, active: "0" }, autosave: true }
    assert_response :success
    assert_not type.reload.active
  end

  test "edit shows the switch reflecting the saved state with its own label" do
    type = create(:oroshi_payment_receipt_adjustment_type, active: false)
    get edit_oroshi_payment_receipt_adjustment_type_path(type)
    assert_response :success
    assert_select "input[type=checkbox][name='payment_receipt_adjustment_type[active]']:not([checked])"
    assert_no_match I18n.t("oroshi.production_zone.active"), response.body
  end
end
