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

ActiveRecord::Schema[8.1].define(version: 2026_12_27_180000) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "alert_rules", force: :cascade do |t|
    t.bigint "home_id", null: false
    t.decimal "min_yearly_saving", null: false
    t.boolean "active", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["home_id"], name: "index_alert_rules_on_home_id", unique: true
  end

  create_table "alerts", force: :cascade do |t|
    t.bigint "home_id", null: false
    t.bigint "offer_id", null: false
    t.decimal "yearly_saving", null: false
    t.datetime "sent_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["home_id"], name: "index_alerts_on_home_id"
    t.index ["offer_id"], name: "index_alerts_on_offer_id"
  end

  create_table "contracts", force: :cascade do |t|
    t.bigint "home_id", null: false
    t.bigint "offer_id", comment: "Null when the prices were typed in"
    t.decimal "power_per_day", null: false
    t.decimal "flat_per_kwh"
    t.decimal "peak_per_kwh"
    t.decimal "off_peak_per_kwh"
    t.decimal "mandatory_services_per_year", default: "0.0", null: false
    t.decimal "discount_per_year", default: "0.0", null: false
    t.decimal "power_discount", default: "0.0", null: false
    t.decimal "energy_discount", default: "0.0", null: false
    t.decimal "discount_per_kwh", default: "0.0", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["home_id"], name: "index_contracts_on_home_id", unique: true
    t.index ["offer_id"], name: "index_contracts_on_offer_id"
  end

  create_table "homes", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.decimal "contracted_power_kva", null: false
    t.string "tariff_type", null: false
    t.decimal "yearly_kwh"
    t.decimal "yearly_kwh_peak"
    t.decimal "yearly_kwh_off_peak"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_homes_on_user_id"
  end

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

  create_table "sessions", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_sessions_on_user_id"
  end

  create_table "solid_queue_batch_executions", force: :cascade do |t|
    t.bigint "job_id", null: false
    t.bigint "batch_id", null: false
    t.datetime "created_at", null: false
    t.index ["batch_id"], name: "index_solid_queue_batch_executions_on_batch_id"
    t.index ["job_id"], name: "index_solid_queue_batch_executions_on_job_id", unique: true
  end

  create_table "solid_queue_batches", force: :cascade do |t|
    t.string "active_job_batch_id"
    t.string "description"
    t.text "on_finish"
    t.text "on_success"
    t.text "on_failure"
    t.text "metadata"
    t.integer "total_jobs", default: 0, null: false
    t.integer "completed_jobs", default: 0, null: false
    t.integer "failed_jobs", default: 0, null: false
    t.datetime "enqueued_at"
    t.datetime "finished_at"
    t.datetime "failed_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["active_job_batch_id"], name: "index_solid_queue_batches_on_active_job_batch_id", unique: true
    t.index ["finished_at"], name: "index_solid_queue_batches_on_finished_at"
  end

  create_table "solid_queue_blocked_executions", force: :cascade do |t|
    t.bigint "job_id", null: false
    t.string "queue_name", null: false
    t.integer "priority", default: 0, null: false
    t.string "concurrency_key", null: false
    t.datetime "expires_at", null: false
    t.datetime "created_at", null: false
    t.index ["concurrency_key", "priority", "job_id"], name: "index_solid_queue_blocked_executions_for_release"
    t.index ["expires_at", "concurrency_key"], name: "index_solid_queue_blocked_executions_for_maintenance"
    t.index ["job_id"], name: "index_solid_queue_blocked_executions_on_job_id", unique: true
  end

  create_table "solid_queue_claimed_executions", force: :cascade do |t|
    t.bigint "job_id", null: false
    t.bigint "process_id"
    t.datetime "created_at", null: false
    t.index ["job_id"], name: "index_solid_queue_claimed_executions_on_job_id", unique: true
    t.index ["process_id", "job_id"], name: "index_solid_queue_claimed_executions_on_process_id_and_job_id"
  end

  create_table "solid_queue_failed_executions", force: :cascade do |t|
    t.bigint "job_id", null: false
    t.text "error"
    t.datetime "created_at", null: false
    t.index ["job_id"], name: "index_solid_queue_failed_executions_on_job_id", unique: true
  end

  create_table "solid_queue_jobs", force: :cascade do |t|
    t.string "queue_name", null: false
    t.string "class_name", null: false
    t.text "arguments"
    t.integer "priority", default: 0, null: false
    t.string "active_job_id"
    t.datetime "scheduled_at"
    t.datetime "finished_at"
    t.string "concurrency_key"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "batch_id"
    t.index ["active_job_id"], name: "index_solid_queue_jobs_on_active_job_id"
    t.index ["batch_id"], name: "index_solid_queue_jobs_on_batch_id"
    t.index ["class_name"], name: "index_solid_queue_jobs_on_class_name"
    t.index ["finished_at"], name: "index_solid_queue_jobs_on_finished_at"
    t.index ["queue_name", "finished_at"], name: "index_solid_queue_jobs_for_filtering"
    t.index ["scheduled_at", "finished_at"], name: "index_solid_queue_jobs_for_alerting"
  end

  create_table "solid_queue_pauses", force: :cascade do |t|
    t.string "queue_name", null: false
    t.datetime "created_at", null: false
    t.index ["queue_name"], name: "index_solid_queue_pauses_on_queue_name", unique: true
  end

  create_table "solid_queue_processes", force: :cascade do |t|
    t.string "kind", null: false
    t.datetime "last_heartbeat_at", null: false
    t.bigint "supervisor_id"
    t.integer "pid", null: false
    t.string "hostname"
    t.text "metadata"
    t.datetime "created_at", null: false
    t.string "name", null: false
    t.index ["last_heartbeat_at"], name: "index_solid_queue_processes_on_last_heartbeat_at"
    t.index ["name", "supervisor_id"], name: "index_solid_queue_processes_on_name_and_supervisor_id", unique: true
    t.index ["supervisor_id"], name: "index_solid_queue_processes_on_supervisor_id"
  end

  create_table "solid_queue_ready_executions", force: :cascade do |t|
    t.bigint "job_id", null: false
    t.string "queue_name", null: false
    t.integer "priority", default: 0, null: false
    t.datetime "created_at", null: false
    t.index ["job_id"], name: "index_solid_queue_ready_executions_on_job_id", unique: true
    t.index ["priority", "job_id"], name: "index_solid_queue_poll_all"
    t.index ["queue_name", "priority", "job_id"], name: "index_solid_queue_poll_by_queue"
  end

  create_table "solid_queue_recurring_executions", force: :cascade do |t|
    t.bigint "job_id", null: false
    t.string "task_key", null: false
    t.datetime "run_at", null: false
    t.datetime "created_at", null: false
    t.index ["job_id"], name: "index_solid_queue_recurring_executions_on_job_id", unique: true
    t.index ["task_key", "run_at"], name: "index_solid_queue_recurring_executions_on_task_key_and_run_at", unique: true
  end

  create_table "solid_queue_recurring_tasks", force: :cascade do |t|
    t.string "key", null: false
    t.string "schedule", null: false
    t.string "command", limit: 2048
    t.string "class_name"
    t.text "arguments"
    t.string "queue_name"
    t.integer "priority", default: 0
    t.boolean "static", default: true, null: false
    t.text "description"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["key"], name: "index_solid_queue_recurring_tasks_on_key", unique: true
    t.index ["static"], name: "index_solid_queue_recurring_tasks_on_static"
  end

  create_table "solid_queue_scheduled_executions", force: :cascade do |t|
    t.bigint "job_id", null: false
    t.string "queue_name", null: false
    t.integer "priority", default: 0, null: false
    t.datetime "scheduled_at", null: false
    t.datetime "created_at", null: false
    t.index ["job_id"], name: "index_solid_queue_scheduled_executions_on_job_id", unique: true
    t.index ["scheduled_at", "priority", "job_id"], name: "index_solid_queue_dispatch_all"
  end

  create_table "solid_queue_semaphores", force: :cascade do |t|
    t.string "key", null: false
    t.integer "value", default: 1, null: false
    t.datetime "expires_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["expires_at"], name: "index_solid_queue_semaphores_on_expires_at"
    t.index ["key", "value"], name: "index_solid_queue_semaphores_on_key_and_value"
    t.index ["key"], name: "index_solid_queue_semaphores_on_key", unique: true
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

  create_table "users", force: :cascade do |t|
    t.string "email", null: false
    t.string "password_digest", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["email"], name: "index_users_on_email", unique: true
  end

  add_foreign_key "alert_rules", "homes", on_delete: :cascade
  add_foreign_key "alerts", "homes", on_delete: :cascade
  add_foreign_key "alerts", "offers"
  add_foreign_key "contracts", "homes", on_delete: :cascade
  add_foreign_key "contracts", "offers"
  add_foreign_key "homes", "users", on_delete: :cascade
  add_foreign_key "offer_prices", "offers"
  add_foreign_key "offers", "suppliers"
  add_foreign_key "sessions", "users", on_delete: :cascade
  add_foreign_key "solid_queue_batch_executions", "solid_queue_batches", column: "batch_id", on_delete: :cascade
  add_foreign_key "solid_queue_batch_executions", "solid_queue_jobs", column: "job_id", on_delete: :cascade
  add_foreign_key "solid_queue_blocked_executions", "solid_queue_jobs", column: "job_id", on_delete: :cascade
  add_foreign_key "solid_queue_claimed_executions", "solid_queue_jobs", column: "job_id", on_delete: :cascade
  add_foreign_key "solid_queue_failed_executions", "solid_queue_jobs", column: "job_id", on_delete: :cascade
  add_foreign_key "solid_queue_ready_executions", "solid_queue_jobs", column: "job_id", on_delete: :cascade
  add_foreign_key "solid_queue_recurring_executions", "solid_queue_jobs", column: "job_id", on_delete: :cascade
  add_foreign_key "solid_queue_scheduled_executions", "solid_queue_jobs", column: "job_id", on_delete: :cascade
end
