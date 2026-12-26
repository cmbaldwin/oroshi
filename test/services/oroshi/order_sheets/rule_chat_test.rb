# frozen_string_literal: true

require "test_helper"
require_relative "../../../support/order_sheet_reading_helpers"

class Oroshi::OrderSheets::RuleChatTest < ActiveSupport::TestCase
  include OrderSheetReadingHelpers

  Chat = Oroshi::OrderSheets::RuleChat

  setup do
    @user = create(:user, :admin)
    @buyer = create(:oroshi_buyer)
    @variation = create(:oroshi_product_variation)
    create(:oroshi_order_sheet_layout, :active, buyer: @buyer, product_variation: @variation)
    @client = Oroshi::OrderSheets::GeminiClient.new(api_key: KEY, model: "main-model", fallback_model: nil)
  end

  def stub_chat(actions, reply: "提案します。")
    stub_request(:post, MODEL_URL).to_return(status: 200, body:
      { candidates: [ { finishReason: "STOP", content: { parts: [ { text: { reply: reply, actions: actions }.to_json } ] } } ] }.to_json)
  end

  def ask(actions)
    stub_chat(actions)
    Chat.call("A店は卸先Aです", user: @user, client: @client)
    Oroshi::OrderSheetRuleMessage.where(role: "assistant").last
  end

  def alias_action(**extra)
    { type: "create", category: "buyer_alias", title: "A店", aliases: [ "A店" ], buyer_id: @buyer.id }.merge(extra)
  end

  test "stores both turns and proposals without changing any rule" do
    message = nil
    assert_no_difference "Oroshi::OrderSheetRule.count" do
      message = ask([ alias_action ])
    end
    assert_equal %w[user assistant], Oroshi::OrderSheetRuleMessage.order(:id).pluck(:role)
    assert_equal @buyer.id, message.actions.dig(0, "attributes", "metadata", "buyer_id")
    assert_requested(:post, MODEL_URL) { |r| !r.body.include?("inline_data") && r.body.include?("A店は卸先Aです") }
  end

  test "drops invalid proposals, unknown keys and anything past ten" do
    message = ask([ alias_action(buyer_id: 0), alias_action(section_key: "nope"), { type: "delete", rule_id: 1 },
                    { type: "update", rule_id: 999_999, title: "x" },
                    alias_action(origin: "learned", priority: 1, section_key: "s_test1") ])
    assert_equal 1, message.actions.size
    assert_equal %w[category metadata title], message.actions.first["attributes"].keys.sort
    assert_includes message.content, "4"

    assert_equal 10, ask(Array.new(12) { alias_action }).actions.size
  end

  test "a model failure saves nothing" do
    stub_request(:post, MODEL_URL).to_return(status: 500)
    assert_raises(Oroshi::OrderSheets::GeminiClient::Retryable) { Chat.call("hi", user: @user, client: @client) }
    assert_equal 0, Oroshi::OrderSheetRuleMessage.count
  end

  test "apply creates once" do
    message = ask([ alias_action ])
    assert_difference "Oroshi::OrderSheetRule.count", 1 do
      assert_equal :applied, Chat.apply(message, 0, user: @user)
      assert_equal :already_applied, Chat.apply(message, 0, user: @user)
    end
    rule = Oroshi::OrderSheetRule.last
    assert_equal [ "manual", 100, true, @user ], [ rule.origin, rule.priority, rule.active, rule.created_by ]
    assert message.reload.actions.first["applied_at"]
    assert_equal :invalid, Chat.apply(message, 5, user: @user)
    assert_equal :invalid, Chat.apply(message, nil, user: @user)
  end

  test "apply checks again: a target switched off or a rule deleted since" do
    rule = create(:oroshi_order_sheet_rule)
    message = ask([ alias_action, { type: "update", rule_id: rule.id, instruction: "新しい指示" } ])
    @buyer.update_columns(active: false)
    rule.destroy!
    assert_no_difference "Oroshi::OrderSheetRule.count" do
      assert_equal :invalid, Chat.apply(message, 0, user: @user)
      assert_equal :invalid, Chat.apply(message, 1, user: @user)
    end
  end

  test "update merges conditions, toggle sets the asked state even with a lost target" do
    rule = create(:oroshi_order_sheet_rule, :product_mapping)
    message = ask([ { type: "update", rule_id: rule.id, section_key: "s_test1" } ])
    assert_equal :applied, Chat.apply(message, 0, user: @user)
    assert_equal({ "pack_size" => 10, "section_key" => "s_test1", "product_variation_id" => rule.metadata["product_variation_id"] },
                 rule.reload.metadata)

    message = ask([ { type: "toggle", rule_id: rule.id, active: false } ])
    @variation.update_columns(active: false)
    assert_equal :applied, Chat.apply(message, 0, user: @user)
    assert_not rule.reload.active
  end
end
