class CreateTaxRules < ActiveRecord::Migration[8.1]
  def change
    create_table :tax_rules do |t|
      t.string :kind, null: false
      t.decimal :value, null: false
      t.date :valid_from, null: false
      t.date :valid_to, comment: "Exclusive. Null while no change is known"
      t.timestamps

      t.index [ :kind, :valid_from ], unique: true
      t.check_constraint "valid_to > valid_from", name: "tax_rules_valid_period"
    end
  end
end
