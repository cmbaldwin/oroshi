# frozen_string_literal: true

# Reading rules and the chat that proposes changes to them.
class Oroshi::OrderSheetRulesController < Oroshi::ApplicationController
  include Oroshi::OrderSheetAccess

  MESSAGES_SHOWN = 40

  sends_to_ai only: %i[chat]

  before_action :set_rule, only: %i[edit update destroy toggle]

  def index
    @proposals, rules = Oroshi::OrderSheetRule.visible.order(:priority, :id).partition(&:proposed?)
    @proposals = [] unless Oroshi.configuration.order_sheet_rule_proposals
    @rules = rules.group_by(&:category)
    @weeks = Oroshi::OrderSheets::History.new.weekly
    @messages = Oroshi::OrderSheetRuleMessage.order(id: :desc).limit(MESSAGES_SHOWN).to_a.reverse
  end

  def new
    category = params[:category].presence_in(Oroshi::OrderSheetRule::METADATA_KEYS.keys) || "extraction"
    @rule = Oroshi::OrderSheetRule.new(category: category)
  end

  def edit; end

  def create
    category = oroshi_params(:order_sheet_rule)[:category].to_s
    @rule = Oroshi::OrderSheetRule.new(category: category, created_by: current_user)
    save_rule(:new)
  end

  def update = save_rule(:edit)

  # A learned rule is only hidden, so it is not learned again.
  def destroy
    @rule.origin == "learned" ? @rule.update_columns(hidden_at: Time.current) : @rule.destroy!
    back_to_rules(notice: t("oroshi.order_sheets.rules.destroy.destroyed"))
  end

  # Not validated: a rule whose buyer is gone must still be switchable.
  def toggle
    @rule.active = !@rule.active
    @rule.save!(validate: false)
    back_to_rules
  end

  def chat
    return back_to_rules(alert: t("oroshi.order_sheets.rules.chat.empty"), anchor: "chat") if params[:content].blank?

    Oroshi::OrderSheets::RuleChat.call(params[:content].to_s, user: current_user)
    back_to_rules(anchor: "chat")
  rescue Oroshi::OrderSheets::GeminiClient::Error => e
    Rails.logger.warn("[OrderSheets::RuleChat] #{e.code} status=#{e.status} model=#{e.model}")
    flash[:order_sheet_rule_draft] = params[:content].to_s.first(Oroshi::OrderSheets::RuleChat::MAX_MESSAGE)
    reason = t("oroshi.order_sheets.errors.#{e.code}", default: :"oroshi.order_sheets.errors.unexpected")
    back_to_rules(alert: t("oroshi.order_sheets.rules.chat.failed", reason: reason), anchor: "chat")
  end

  # Takes only which proposal of which stored reply; everything else comes from the database.
  def apply
    message = Oroshi::OrderSheetRuleMessage.where(role: "assistant").find(params[:message_id])
    index = params[:index].to_s[/\A\d{1,3}\z/]&.to_i
    result = Oroshi::OrderSheets::RuleChat.apply(message, index, user: current_user)
    back_to_rules(**{ (result == :applied ? :notice : :alert) => t("oroshi.order_sheets.rules.apply.#{result}") }, anchor: "chat")
  end

  def clear_chat
    Oroshi::OrderSheetRuleMessage.delete_all
    back_to_rules(notice: t("oroshi.order_sheets.rules.clear_chat.cleared"), anchor: "chat")
  end

  private

  def order_sheet_model = Oroshi::OrderSheetRule

  def set_rule
    @rule = Oroshi::OrderSheetRule.visible.find(params[:id])
  end

  def back_to_rules(anchor: nil, **flashes)
    redirect_to order_sheet_rules_path(anchor: anchor), status: :see_other, **flashes
  end

  def save_rule(form)
    @rule.assign_attributes(rule_attributes)
    return back_to_rules(notice: t("oroshi.order_sheets.rules.create.saved")) if @rule.save

    render form, status: :unprocessable_entity
  end

  def rule_attributes
    permitted = oroshi_params(:order_sheet_rule).permit(
      :title, :instruction, :priority, :active,
      metadata: %i[section_key aliases buyer_id variant pack_size product_variation_id]
    )
    return permitted.to_h unless permitted.key?(:metadata)

    data = permitted.delete(:metadata).to_h
    data["aliases"] = data["aliases"].to_s.split(/[,、，\n]/).map(&:strip).compact_blank if data.key?("aliases")
    %w[buyer_id pack_size product_variation_id].each do |key|
      data[key] = Integer(data[key], 10, exception: false) if data[key].present?
    end
    keys = Oroshi::OrderSheetRule::METADATA_KEYS.fetch(@rule.category, [])
    permitted.to_h.merge(metadata: data.slice(*keys).compact_blank)
  end
end
