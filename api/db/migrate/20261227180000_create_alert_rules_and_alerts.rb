class CreateAlertRulesAndAlerts < ActiveRecord::Migration[8.1]
  def change
    create_table :alert_rules do |t|
      t.references :home, null: false, foreign_key: { on_delete: :cascade }, index: { unique: true }
      t.decimal :min_yearly_saving, null: false
      t.boolean :active, null: false, default: true
      t.timestamps
    end

    create_table :alerts do |t|
      t.references :home, null: false, foreign_key: { on_delete: :cascade }
      t.references :offer, null: false, foreign_key: true
      t.decimal :yearly_saving, null: false
      t.datetime :sent_at, null: false
      t.timestamps
    end
  end
end
