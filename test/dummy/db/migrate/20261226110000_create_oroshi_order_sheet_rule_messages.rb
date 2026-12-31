# frozen_string_literal: true

# The rule chat thread. An assistant message keeps its proposed rule changes in +actions+
# until a person applies them.
class CreateOroshiOrderSheetRuleMessages < ActiveRecord::Migration[8.1]
  def change
    create_table :oroshi_order_sheet_rule_messages do |t|
      t.string :role, null: false # user | assistant
      t.text :content, null: false
      t.json :actions, null: false
      t.references :user, foreign_key: { on_delete: :nullify }, index: false
      t.datetime :created_at, null: false
    end
  end
end
