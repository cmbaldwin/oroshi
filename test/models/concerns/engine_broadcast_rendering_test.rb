# frozen_string_literal: true

require "test_helper"

# Regression: broadcasts rendered via the host ApplicationController raised
# `undefined method 'supply_path'` when saving supplies quickly. test_helper
# no-ops Turbo's broadcast_* methods, so these tests render each model's
# broadcast payload explicitly through the same path Turbo uses
# (broadcast_rendering_with_defaults), with the options the model's callbacks pass.
class Oroshi::EngineBroadcastRenderingTest < ActiveSupport::TestCase
  include ActionView::RecordIdentifier

  def render_broadcast(record, **options)
    opts = record.send(:broadcast_rendering_with_defaults, { target: dom_id(record) }.merge(options))
    assert_nil opts[:partial], "partial should be pre-rendered by the engine"
    assert opts[:html].present?, "expected rendered html"
    opts[:html]
  end

  test "supply broadcasts are pre-rendered with engine routes" do
    html = render_broadcast(create(:oroshi_supply))
    assert_includes html, "<form"
  end

  test "order create/update broadcast renders the order partial" do
    order = create(:oroshi_order)
    html = render_broadcast(order)
    assert_includes html, dom_id(order)
  end

  test "order destroy broadcast renders the template partial when a template remains" do
    template = create(:oroshi_order_template)
    html = render_broadcast(template.order, partial: "oroshi/orders/dashboard/orders/template",
                                            locals: { order_template: template })
    assert_includes html, dom_id(template)
  end

  test "order template update broadcast renders with the locals its callback passes" do
    template = create(:oroshi_order_template)
    captured = nil
    template.expects(:broadcast_replace_to).with { |*_streams, **kwargs| captured = kwargs }
    template.update!(notes: "updated")
    html = render_broadcast(template, **captured.slice(:partial, :locals))
    assert_includes html, dom_id(template)
  end

  test "invoice broadcast renders the invoice partial" do
    invoice = create(:oroshi_invoice)
    html = render_broadcast(invoice)
    assert_includes html, dom_id(invoice)
  end

  test "supply date refresh broadcasts do not raise" do
    supply_date = create(:oroshi_supply).supply_date
    assert_nothing_raised { supply_date.send(:broadcast_refreshes) }
  end
end
