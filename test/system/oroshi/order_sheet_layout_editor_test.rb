# frozen_string_literal: true

require "application_system_test_case"
require "sass-embedded"

class Oroshi::OrderSheetLayoutEditorTest < ApplicationSystemTestCase
  include JavaScriptTest

  setup do
    @buyer = create(:oroshi_buyer)
    @layout = create(:oroshi_order_sheet_layout, buyer: @buyer)
    login_as create(:user, :admin), scope: :user
    visit oroshi_order_sheet_layout_path(@layout)
    click_on I18n.t("oroshi.order_sheet_layouts.show.edit")
    assert_selector ".layout-input", visible: :all # transparent until something is typed
    add_styles
  end

  # The dummy app does not serve the engine's stylesheet; without this empty cells have no size.
  def add_styles
    css = Sass.compile(Oroshi::Engine.root.join("app/assets/stylesheets/oroshi/order_sheets/_layouts.scss").to_s).css
    execute_script("document.head.appendChild(document.createElement('style')).textContent = arguments[0]", css)
  end

  def cell(address)
    row, pair = address.split(":")
    ".layout-cell[data-r='#{row}'][data-q='#{pair}']"
  end

  def keys(*input) = page.driver.browser.action.send_keys(*input).perform

  def save
    click_on I18n.t("oroshi.order_sheet_layouts.edit.save")
    assert_selector ".text-success"
    @layout.reload.grid["cells"]
  end

  test "typing, composing, arrows, delete, rows, widening and moving" do
    find(cell("5:1")).click
    keys "卸先X", :enter
    assert_selector "#{cell('5:1')} .layout-text", text: "卸先X"
    assert_selector "#{cell('6:1')}[aria-selected='true']"

    # An Enter that only confirms an IME composition must not move or commit.
    keys "か"
    execute_script(<<~JS)
      document.activeElement.dispatchEvent(new KeyboardEvent("keydown", { key: "Enter", isComposing: true, bubbles: true }))
    JS
    assert_selector "#{cell('6:1')}[aria-selected='true']"
    assert_no_selector "#{cell('6:1')} .layout-text"
    keys :escape, :arrow_up, :delete
    assert_no_selector "#{cell('5:1')} .layout-text"
    # The keyboard stays in the grid after a redraw.
    keys :arrow_down, :arrow_down
    assert_selector "#{cell('7:1')}[aria-selected='true']"

    find(cell("2:1")).click
    click_on I18n.t("oroshi.order_sheet_layouts.edit.insert_row")
    assert_selector "#{cell('3:1')} .layout-text", text: "卸先A"

    # Re-confirming a custom printed name keeps the buyer it belongs to.
    find(cell("3:1")).click
    fill_in "layout_label", with: "別名A"
    find(cell("3:1")).click
    keys :enter, :enter

    find(cell("1:1")).click
    fill_in "layout_span", with: "2"
    find("#layout_section_label").click
    assert_selector "#{cell('1:1')}[style*='span 2']"
    cells = save
    assert_equal 2, cells["1:1"]["span"]
    assert_equal [ "別名A", @buyer.id ], cells.fetch("3:1").values_at("label", "buyer_id")

    find(cell("1:1")).click
    page.driver.browser.action.key_down(:alt).send_keys(:arrow_down).key_up(:alt).perform
    assert_selector "#{cell('2:1')}.is-header"
    assert_equal "header", save.dig("2:1", "type")
  end
end
