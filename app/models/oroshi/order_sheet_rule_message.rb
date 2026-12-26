# frozen_string_literal: true

# One turn of the rule chat. +actions+ are the assistant's proposals, already sanitized;
# applying one checks it again (Oroshi::OrderSheets::RuleChat.apply).
class Oroshi::OrderSheetRuleMessage < ApplicationRecord
  belongs_to :user, class_name: "::User", optional: true

  attribute :actions, default: -> { [] }

  validates :role, inclusion: { in: %w[user assistant] }
  validates :content, presence: true
end
