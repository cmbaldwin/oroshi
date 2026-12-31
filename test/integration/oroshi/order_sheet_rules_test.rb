# frozen_string_literal: true

require "test_helper"
require_relative "../../support/order_sheet_reading_helpers"

class Oroshi::OrderSheetRulesControllerTest < ActionDispatch::IntegrationTest
  include OrderSheetReadingHelpers

  setup do
    @admin = create(:user, :admin)
    @buyer = create(:oroshi_buyer)
    sign_in @admin
  end

  teardown do
    Oroshi.configuration.gemini_api_key = nil
    Oroshi.configuration.order_sheet_rule_proposals = true
  end

  def message_with(action)
    Oroshi::OrderSheetRuleMessage.create!(role: "assistant", content: "提案", actions: [ action ])
  end

  def create_action(title)
    { "type" => "create", "attributes" => { "category" => "extraction", "title" => title, "instruction" => "読む" } }
  end

  test "create, edit, toggle and delete a rule by hand" do
    post oroshi_order_sheet_rules_path, params: { order_sheet_rule: {
      category: "buyer_alias", title: "A店", priority: "50", active: "1",
      metadata: { aliases: "A店、エー, ", buyer_id: @buyer.id.to_s, section_key: "", pack_size: "3" }
    } }
    rule = Oroshi::OrderSheetRule.last
    assert_redirected_to oroshi_order_sheet_rules_path
    assert_equal({ "aliases" => %w[A店 エー], "buyer_id" => @buyer.id }, rule.metadata)
    assert_equal [ @admin, 50 ], [ rule.created_by, rule.priority ]

    get edit_oroshi_order_sheet_rule_path(rule)
    assert_response :success
    patch oroshi_order_sheet_rule_path(rule), params: { order_sheet_rule: { title: "", category: "extraction" } }
    assert_response :unprocessable_entity
    patch oroshi_order_sheet_rule_path(rule), params: { order_sheet_rule: { title: "新", category: "extraction" } }
    assert_equal %w[新 buyer_alias], [ rule.reload.title, rule.category ]

    post toggle_oroshi_order_sheet_rule_path(rule)
    assert_not rule.reload.active
    delete oroshi_order_sheet_rule_path(rule)
    assert_not Oroshi::OrderSheetRule.exists?(rule.id)
  end

  test "deleting a learned rule hides it" do
    rule = create(:oroshi_order_sheet_rule, origin: "learned")
    delete oroshi_order_sheet_rule_path(rule)
    assert rule.reload.hidden_at
    get edit_oroshi_order_sheet_rule_path(rule)
    assert_response :not_found
  end

  test "the list marks inactive targets and renders in both languages" do
    create(:oroshi_order_sheet_rule, :buyer_alias, title: "別名ルール")
    create(:oroshi_order_sheet_rule, :product_mapping)
    create(:oroshi_order_sheet_layout, :active)
    message_with(create_action("提案ルール"))
    Oroshi::Buyer.where(id: Oroshi::OrderSheetRule.find_by!(category: "buyer_alias").metadata["buyer_id"]).update_all(active: false)

    %w[ja en].each do |locale|
      [ oroshi_order_sheet_rules_path(locale: locale), new_oroshi_order_sheet_rule_path(category: "product_mapping", locale: locale) ].each do |path|
        get path
        assert_response :success
        assert_not_includes response.body, "translation_missing"
        assert_not_includes response.body, "Translation missing"
      end
    end
    get oroshi_order_sheet_rules_path
    assert_select ".order-sheets-rule .is-warn", 1
    assert_select ".order-sheets-proposal form[action=?]", apply_oroshi_order_sheet_rules_path
  end

  test "employees see rules and proposals but no buttons" do
    create(:oroshi_order_sheet_rule)
    message_with(create_action("提案ルール"))
    sign_in create(:user, :employee)
    get oroshi_order_sheet_rules_path
    assert_response :success
    assert_select ".order-sheets-rules form", 0
  end

  test "apply uses only the stored proposal, whatever else is posted" do
    message = message_with(create_action("保存された提案"))
    assert_difference "Oroshi::OrderSheetRule.count", 1 do
      post apply_oroshi_order_sheet_rules_path, params: {
        message_id: message.id, index: "0", title: "改ざん", attributes: { title: "改ざん" },
        action_data: { type: "toggle" }
      }
    end
    assert_equal "保存された提案", Oroshi::OrderSheetRule.last.title
    post apply_oroshi_order_sheet_rules_path, params: { message_id: message.id, index: "0" }
    assert_equal I18n.t("oroshi.order_sheets.rules.apply.already_applied"), flash[:alert]
    post apply_oroshi_order_sheet_rules_path, params: { message_id: message.id, index: "-1" }
    assert_equal I18n.t("oroshi.order_sheets.rules.apply.invalid"), flash[:alert]
  end

  test "chat stores a proposal and reports a failure without losing the text" do
    use_gemini_key
    reply = { candidates: [ { content: { parts: [ { text: { reply: "はい", actions: [] }.to_json } ] } } ] }.to_json
    stub_request(:post, MODEL_URL).to_return({ status: 200, body: reply }, { status: 403 })
    post chat_oroshi_order_sheet_rules_path, params: { content: "こんにちは" }
    assert_equal 2, Oroshi::OrderSheetRuleMessage.count

    post chat_oroshi_order_sheet_rules_path, params: { content: "もう一度" }
    assert_includes flash[:alert], I18n.t("oroshi.order_sheets.errors.invalid_key")
    assert_equal "もう一度", flash[:order_sheet_rule_draft]
    assert_equal 2, Oroshi::OrderSheetRuleMessage.count

    delete clear_chat_oroshi_order_sheet_rules_path
    assert_equal 0, Oroshi::OrderSheetRuleMessage.count
  end

  test "chat is refused when scanning is off" do
    Oroshi.configuration.order_sheet_scanning = false
    post chat_oroshi_order_sheet_rules_path, params: { content: "x" }
    assert_equal I18n.t("oroshi.authorization.scanning_off"), flash[:alert]
  ensure
    Oroshi.configuration.order_sheet_scanning = true
  end

  def proposal
    scan = create(:oroshi_order_sheet_scan, :confirmed)
    create(:oroshi_order_sheet_reading, scan: scan)
    create(:oroshi_order_sheet_rule, :buyer_alias, origin: "learned", active: false, learned_key: "k#{scan.id}", title: "学習した別名",
           evidence: { "proposed" => true, "scan_ids" => [ scan.id ] })
  end

  test "a proposal is asked about apart from the rules; yes turns it on, no hides it" do
    rule = proposal
    %w[ja en].each do |locale|
      get oroshi_order_sheet_rules_path(locale: locale)
      assert_response :success
      assert_no_match(/translation.missing/i, response.body)
    end
    assert_select "#learning #rule-#{rule.id} a[href=?]", oroshi_order_sheet_scan_path(rule.evidence["scan_ids"].first)
    assert_select "#learning table tbody tr", 1
    assert_select "#rules-buyer_alias .order-sheets-rule", 0
    get oroshi_order_sheets_path
    assert_select ".order-sheets-action .is-warn", 1

    post toggle_oroshi_order_sheet_rule_path(rule)
    assert_equal [ true, false ], [ rule.reload.active, rule.proposed? ]
    assert rule.evidence["enabled_at"]
    get oroshi_order_sheet_rules_path
    assert_select "#learning .order-sheets-rule", 0
    assert_select "#rules-buyer_alias #rule-#{rule.id} .is-teal", 1
    post toggle_oroshi_order_sheet_rule_path(rule)
    assert_equal [ false, false ], [ rule.reload.active, rule.proposed? ]

    refused = proposal
    delete oroshi_order_sheet_rule_path(refused)
    assert refused.reload.hidden_at
    assert_not refused.active
  end

  test "employees see proposals but cannot answer them" do
    rule = proposal
    sign_in create(:user, :employee)
    get oroshi_order_sheet_rules_path
    assert_select "#learning #rule-#{rule.id}", 1
    assert_select "#learning form", 0
    post toggle_oroshi_order_sheet_rule_path(rule)
    assert_not rule.reload.active
  end

  test "with proposals off they are neither shown nor counted, and stay stored" do
    rule = proposal
    Oroshi.configuration.order_sheet_rule_proposals = false
    get oroshi_order_sheet_rules_path
    assert_response :success
    assert_select "#learning .order-sheets-rule", 0
    assert_select "#rules-buyer_alias .order-sheets-rule", 0
    assert_select "#rule-#{rule.id}", 0
    get oroshi_order_sheets_path
    assert_select ".order-sheets-action .is-warn", 0
    assert rule.reload.proposed?
  end

  test "the learning hint mentions the one-sheet question only while proposals are on" do
    { true => "hint", false => "hint_without_proposals" }.each do |on, key|
      Oroshi.configuration.order_sheet_rule_proposals = on
      %i[ja en].each do |locale|
        get oroshi_order_sheet_rules_path(locale: locale)
        assert_select "#learning .order-sheets-rules-hint", I18n.t("oroshi.order_sheets.learning.#{key}", locale: locale)
      end
    end
  end

  test "a rule switched off by learning says why" do
    rule = proposal
    rule.update_columns(evidence: { "scan_ids" => [ 0 ], "switched_off_by" => rule.evidence["scan_ids"] })
    get oroshi_order_sheet_rules_path
    assert_includes css_select("#rule-#{rule.id}").text, I18n.t("oroshi.order_sheets.learning.switched_off")
  end
end
