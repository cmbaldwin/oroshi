# frozen_string_literal: true

require "application_system_test_case"

# Layer 3: headless-Chrome click-throughs for the flows that broke this session.
# Server-side exceptions surface as test errors (Capybara.raise_server_errors).
class OroshiClickThroughTest < ApplicationSystemTestCase
  include JavaScriptTest

  SUPPLY_DIALOG = "dialog[data-oroshi--supplies--dialog-target='dialog']"

  setup do
    @admin = create(:user, :admin)
    create(:onboarding_progress, :completed, user: @admin)
    login_as(@admin, scope: :user)
  end

  def wait_until(timeout: 5)
    deadline = Time.current + timeout
    until (result = yield)
      raise Minitest::Assertion, "condition not met within #{timeout}s" if Time.current > deadline

      sleep 0.1
    end
    result
  end

  def open_supply_tool_panel
    visit oroshi_supplies_path
    assert_selector ".fc-toolbar-title", text: /\d{4}年\d{1,2}月/, wait: 10
    started = Time.current
    find("button.fc-tankaEntry-button", wait: 10).click
    assert_selector "#{SUPPLY_DIALOG}[open]", wait: 3
    assert_selector ".modal-header", text: "供給ツールパネル", wait: 5
    Time.current - started
  end

  test "supply entry: switching tabs shows no stray 'undefined' and quantities save" do
    supply_date = create(:oroshi_supply_date, :with_supplies)
    visit oroshi_supply_date_path(supply_date.date.to_s)

    links = all("#list-tab button[role=tab]", minimum: 1, wait: 10)
    links.each do |link|
      link.click
      assert_selector "turbo-frame#supply_entry_frame input.quantity", wait: 10
      assert_no_text "undefined"
    end

    input = all("turbo-frame#supply_entry_frame input.quantity:not([disabled])", minimum: 1).first
    input.fill_in(with: "7")
    find("h4", match: :first).click # blur → change → autosave
    assert_no_text "undefined"
    wait_until(timeout: 8) { Oroshi::Supply.where(supply_date: supply_date, quantity: 7).exists? }
  end

  test "供給ツールパネル opens quickly and its tooltips render above the dialog" do
    create(:oroshi_supply_date, :with_supplies)
    elapsed = open_supply_tool_panel
    assert_operator elapsed, :<, 5, "tool panel took #{elapsed.round(2)}s to open"

    within(SUPPLY_DIALOG) do
      tip = first("[data-controller~=tippy]", minimum: 1, wait: 5)
      tip.hover
    end
    # Mounted inside the <dialog> (top layer) — otherwise it renders behind it.
    # (elementFromPoint can't verify stacking: tippy roots are pointer-events: none.)
    assert_selector "#{SUPPLY_DIALOG} [data-tippy-root] .tippy-box", visible: true, wait: 3
  end

  PRICE_FORM = "form[data-oroshi--supplies--supply-price-actions-target=priceForm]"

  test "単価入力 modal submits prices without errors" do
    create(:oroshi_supply_date, :with_supplies)
    open_supply_tool_panel
    within(SUPPLY_DIALOG) do
      price_form = find(PRICE_FORM, wait: 20)
      price_form.first("input[type=number]:not([disabled])", minimum: 1, wait: 5).fill_in(with: "1200")
      price_form.find("input[type=submit], button[type=submit]", match: :first).click
    end
    assert_selector "#{SUPPLY_DIALOG}[open]", wait: 5
    assert_no_text "undefined"
  end

  test "供給ツールパネル date change reloads the panel content" do
    supply_date = create(:oroshi_supply_date, :with_supplies)
    open_supply_tool_panel
    within(SUPPLY_DIALOG) { find(PRICE_FORM, wait: 20) }
    page.execute_script(<<~JS, supply_date.date.to_s)
      const dialog = document.querySelector("#{SUPPLY_DIALOG}");
      for (const name of ["start_date", "end_date"]) {
        const input = dialog.querySelector(`input[name="${name}"]`);
        input.value = arguments[0];
        input.dispatchEvent(new Event("input", { bubbles: true }));
        input.dispatchEvent(new Event("change", { bubbles: true }));
      }
    JS
    within(SUPPLY_DIALOG) do
      find("button[data-oroshi--supplies--calendar-target=modalChangeDateSubmitButton]:not([disabled])", wait: 5).click
      # Regression: the fetch lacked a turbo-stream Accept header, so the panel went blank.
      assert_selector PRICE_FORM, wait: 20
    end
  end

  test "製造表 date box opens the inventory modal" do
    create(:oroshi_order, shipping_date: Time.zone.today)
    visit oroshi_orders_path(date: Time.zone.today.to_s)
    find("a[href$='/production']", match: :first, wait: 15).click
    find("a.production_inventory_link", match: :first, wait: 15).click
    assert_selector "dialog[open]", wait: 5
    assert_selector "turbo-frame#orders_modal_content form", wait: 10
  end

  test "概況 page loads" do
    create(:oroshi_order, shipping_date: Time.zone.today)
    visit oroshi_quick_look_path
    assert_no_text "undefined"
    assert_selector "main, .container, .container-fluid", wait: 10
    assert_no_text "Translation missing"
  end

  test "orders dashboard export toolbar offers PDF and CSV" do
    create(:oroshi_order, shipping_date: Time.zone.today)
    visit oroshi_orders_path(date: Time.zone.today.to_s)
    find("a[href$='/supply_usage']", match: :first, wait: 15).click
    toolbar = find("form[target=_blank] .btn-group", match: :first, wait: 15)
    assert toolbar.all("button[formaction*='.pdf'], button[formaction*='documents']").any?, "no PDF export button"
    assert toolbar.all("button[formaction*='csv']").any?, "no CSV export button"
  end
end
