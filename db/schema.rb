# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_12_22_120000) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "return_requests", force: :cascade do |t|
    t.jsonb "ai_classification"
    t.datetime "created_at", null: false
    t.string "currency", null: false
    t.string "customer_id", null: false
    t.string "decision", default: "pending", null: false
    t.text "description", null: false
    t.jsonb "metadata", default: {}, null: false
    t.string "order_id", null: false
    t.integer "order_value_cents", null: false
    t.string "reason", null: false
    t.string "resolution", default: "none", null: false
    t.datetime "updated_at", null: false
    t.index ["created_at"], name: "index_return_requests_on_created_at"
    t.index ["customer_id"], name: "index_return_requests_on_customer_id"
    t.index ["decision"], name: "index_return_requests_on_decision"
    t.index ["order_id"], name: "index_return_requests_on_order_id"
  end

  create_table "rules", force: :cascade do |t|
    t.jsonb "actions", default: {}, null: false
    t.boolean "active", default: true, null: false
    t.jsonb "conditions", default: {}, null: false
    t.datetime "created_at", null: false
    t.string "name", null: false
    t.integer "priority", null: false
    t.datetime "updated_at", null: false
    t.index ["active", "priority"], name: "index_rules_on_active_and_priority"
    t.index ["name"], name: "index_rules_on_name", unique: true
  end
end
