# frozen_string_literal: true

require "test_helper"

# ApplicationController#set_locale: the language picker's ?locale= choice is
# remembered in a cookie, so it survives the next click (and sign-in pages).
class LocalePersistenceTest < ActionDispatch::IntegrationTest
  setup do
    @user = create(:user, :admin)
    create(:onboarding_progress, :completed, user: @user)
  end

  teardown do
    I18n.locale = I18n.default_locale
    Carmen.i18n_backend.locale = I18n.default_locale
  end

  test "choosing English is remembered on the next request" do
    sign_in @user

    get oroshi_supplies_path(locale: "en")
    assert_response :success
    assert_equal "en", cookies[:locale]
    assert_page_in :en
    assert_equal :en, Carmen.i18n_backend.locale.to_sym

    get oroshi_supplies_path
    assert_response :success
    assert_page_in :en
  end

  test "switching back to Japanese is remembered too" do
    sign_in @user

    get oroshi_supplies_path(locale: "en")
    assert_page_in :en

    get oroshi_supplies_path(locale: "ja")
    assert_equal "ja", cookies[:locale]
    assert_page_in :ja
    assert_equal :ja, Carmen.i18n_backend.locale.to_sym

    get oroshi_supplies_path
    assert_page_in :ja
  end

  test "an unsupported locale param is ignored" do
    sign_in @user

    get oroshi_supplies_path(locale: "xx")
    assert_response :success
    assert_nil cookies[:locale]
    assert_page_in :ja

    get oroshi_supplies_path(locale: "en")
    get oroshi_supplies_path(locale: "xx")
    assert_response :success
    assert_equal "en", cookies[:locale]
    assert_page_in :en
  end

  test "a tampered locale cookie falls back to the default" do
    sign_in @user
    cookies[:locale] = "xx"

    get oroshi_supplies_path
    assert_response :success
    assert_page_in :ja
  end

  test "the sign-in redirect and Devise pages use the chosen language" do
    get oroshi_supplies_path(locale: "en")
    assert_redirected_to new_user_session_path
    assert_equal "en", cookies[:locale]
    assert_equal I18n.t("devise.failure.unauthenticated", locale: :en), flash[:alert]

    get new_user_session_path
    assert_response :success
    assert_equal :en, I18n.locale
  end

  private

  def assert_page_in(locale)
    other = (I18n.available_locales - [ locale ]).first
    assert_includes response.body, I18n.t("oroshi.supplies.index.page_title", locale: locale)
    assert_not_includes response.body, I18n.t("oroshi.supplies.index.page_title", locale: other)
  end
end
