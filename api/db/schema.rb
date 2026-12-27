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

ActiveRecord::Schema[8.1].define(version: 2026_12_27_150000) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "import_runs", force: :cascade do |t|
    t.string "status", null: false
    t.string "checksum"
    t.integer "offers_count"
    t.integer "prices_count"
    t.text "error"
    t.datetime "started_at", null: false
    t.datetime "finished_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["started_at"], name: "index_import_runs_on_started_at"
  end

  create_table "offer_prices", force: :cascade do |t|
    t.bigint "offer_id", null: false
    t.decimal "contracted_power_kva", null: false
    t.string "tariff_type", null: false
    t.decimal "power_per_day", null: false
    t.decimal "flat_per_kwh"
    t.decimal "peak_per_kwh"
    t.decimal "mid_per_kwh"
    t.decimal "off_peak_per_kwh"
    t.date "valid_from", null: false
    t.date "valid_to", comment: "Exclusive. Null while the price is current"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["offer_id", "contracted_power_kva", "tariff_type"], name: "index_offer_prices_on_current_price", unique: true, where: "(valid_to IS NULL)"
    t.index ["offer_id"], name: "index_offer_prices_on_offer_id"
    t.check_constraint "\nCASE tariff_type\n    WHEN 'flat'::text THEN num_nulls(flat_per_kwh) = 0 AND num_nonnulls(peak_per_kwh, mid_per_kwh, off_peak_per_kwh) = 0\n    WHEN 'two_period'::text THEN num_nulls(peak_per_kwh, off_peak_per_kwh) = 0 AND num_nonnulls(flat_per_kwh, mid_per_kwh) = 0\n    WHEN 'three_period'::text THEN num_nulls(peak_per_kwh, mid_per_kwh, off_peak_per_kwh) = 0 AND num_nonnulls(flat_per_kwh) = 0\n    ELSE false\nEND", name: "offer_prices_energy_matches_tariff"
    t.check_constraint "valid_to >= valid_from", name: "offer_prices_valid_period"
  end

  create_table "offers", force: :cascade do |t|
    t.bigint "supplier_id", null: false
    t.string "external_code", null: false
    t.string "name", null: false
    t.boolean "indexed", null: false
    t.boolean "new_customer_discount", null: false
    t.date "starts_on"
    t.date "ends_on"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.decimal "mandatory_services_per_year", default: "0.0", null: false
    t.decimal "discount_per_year", default: "0.0", null: false
    t.decimal "power_discount", default: "0.0", null: false
    t.decimal "energy_discount", default: "0.0", null: false
    t.decimal "discount_per_kwh", default: "0.0", null: false
    t.boolean "restricted", default: false, null: false
    t.text "restrictions", comment: "Who can join, in the supplier's words. Can be null when restricted"
    t.index ["external_code"], name: "index_offers_on_external_code", unique: true
    t.index ["supplier_id"], name: "index_offers_on_supplier_id"
  end

  create_table "suppliers", force: :cascade do |t|
    t.string "code", null: false
    t.string "name", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["code"], name: "index_suppliers_on_code", unique: true
  end

  create_table "tax_rules", force: :cascade do |t|
    t.string "kind", null: false
    t.decimal "value", null: false
    t.date "valid_from", null: false
    t.date "valid_to", comment: "Exclusive. Null while no change is known"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["kind", "valid_from"], name: "index_tax_rules_on_kind_and_valid_from", unique: true
    t.check_constraint "valid_to > valid_from", name: "tax_rules_valid_period"
  end

  add_foreign_key "offer_prices", "offers"
  add_foreign_key "offers", "suppliers"
end
