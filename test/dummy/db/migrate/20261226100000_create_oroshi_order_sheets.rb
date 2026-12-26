# frozen_string_literal: true

# Order sheets (注文票): printable layouts, scanned sheets, the rows read from them, and
# operator rules. Neutral column types only: hosts run SQLite as well as PostgreSQL.
# JSON columns get their defaults from the models (MySQL refuses a default on JSON).
class CreateOroshiOrderSheets < ActiveRecord::Migration[8.1]
  def change
    create_table :oroshi_order_sheet_layouts do |t|
      t.string :version, null: false # "v1", printed on the sheet
      t.string :name
      t.json :grid, null: false
      t.boolean :active, null: false, default: false
      t.datetime :archived_at
      t.references :created_by, foreign_key: { to_table: :users, on_delete: :nullify }, index: false
      t.timestamps
      t.index :version, unique: true
      # Without partial indexes (MySQL) this would allow only one inactive layout.
      if supports_partial_index?
        t.index :active, unique: true, where: "active", name: "idx_order_sheet_one_active_layout"
      end
    end

    create_table :oroshi_order_sheet_scans do |t|
      t.references :layout, foreign_key: { to_table: :oroshi_order_sheet_layouts, on_delete: :nullify }
      t.boolean :layout_pinned, null: false, default: false
      t.string :status, null: false, default: "pending"
      t.date :shipping_date
      t.string :date_source # manual | sheet | filename
      t.json :excluded_sections, null: false
      t.json :raw_extraction, null: false
      t.json :meta, null: false # model, elapsed_ms, usage, stamp
      t.string :error_code
      t.datetime :extraction_started_at
      t.string :extraction_token # stale-job guard
      t.json :confirm_snapshot, null: false
      t.references :uploaded_by, foreign_key: { to_table: :users, on_delete: :nullify }, index: false
      t.references :confirmed_by, foreign_key: { to_table: :users, on_delete: :nullify }, index: false
      t.datetime :confirmed_at
      t.datetime :archived_at
      t.timestamps
      t.index [ :status, :created_at ], name: "idx_order_sheet_scans_status"
      t.index :shipping_date
    end

    create_table :oroshi_order_sheet_scan_items do |t|
      t.references :scan, null: false, index: false,
                          foreign_key: { to_table: :oroshi_order_sheet_scans, on_delete: :cascade }
      t.integer :position, null: false, default: 0
      t.string :cell # "row:pair", nil = not placed
      t.string :section_key
      t.string :buyer_label, :variant_label, :raw_handwriting, :review_note, :reading_uid
      t.decimal :quantity, precision: 10, scale: 2
      t.integer :pack_size
      t.boolean :bundled, :needs_review, :skip, null: false, default: false
      t.decimal :confidence, precision: 4, scale: 3
      t.references :buyer, foreign_key: { to_table: :oroshi_buyers, on_delete: :nullify }
      t.references :product_variation, foreign_key: { to_table: :oroshi_product_variations, on_delete: :nullify },
                                       index: { name: "idx_order_sheet_items_variation" }
      t.json :order_overrides, null: false
      t.references :order, foreign_key: { to_table: :oroshi_orders, on_delete: :nullify }
      t.timestamps
      t.index [ :scan_id, :position ], name: "idx_order_sheet_items_position"
    end

    # Never updated: what the AI said and the first match. Learning compares against it.
    create_table :oroshi_order_sheet_readings do |t|
      t.references :scan, null: false, foreign_key: { to_table: :oroshi_order_sheet_scans, on_delete: :cascade }
      t.string :model
      t.json :rows, null: false
      t.datetime :created_at, null: false
    end

    create_table :oroshi_order_sheet_rules do |t|
      t.string :category, :title, null: false
      t.text :instruction, null: false
      t.json :metadata, :evidence, null: false
      t.boolean :active, null: false, default: true
      t.integer :priority, null: false, default: 100
      t.string :origin, null: false, default: "manual"
      t.string :learned_key
      t.datetime :hidden_at
      t.references :created_by, foreign_key: { to_table: :users, on_delete: :nullify }, index: false
      t.timestamps
      t.index :learned_key, unique: true
      t.index [ :active, :priority ], name: "idx_order_sheet_rules_active"
    end

    add_index :oroshi_orders, [ :shipping_date, :buyer_id, :product_variation_id ],
              name: "idx_oroshi_orders_day_buyer_variation"
  end
end
