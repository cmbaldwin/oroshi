# frozen_string_literal: true

require "test_helper"

class OroshiHelperTest < ActionView::TestCase
  test "oroshi_page_header renders a header card" do
    html = oroshi_page_header("Title", subtitle: "Sub") { "<a>act</a>".html_safe }

    assert_includes html, "fk-header-card"
    assert_includes html, "Sub"
    assert_includes html, "fk-oroshi-header-actions"
  end
end
