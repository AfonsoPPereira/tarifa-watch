class CreateAccountsHomesAndContracts < ActiveRecord::Migration[8.1]
  def change
    create_table :users do |t|
      t.string :email, null: false, index: { unique: true }
      t.string :password_digest, null: false
      t.timestamps
    end

    create_table :sessions do |t|
      t.references :user, null: false, foreign_key: { on_delete: :cascade }
      t.timestamps
    end

    create_table :homes do |t|
      t.references :user, null: false, foreign_key: { on_delete: :cascade }
      t.decimal :contracted_power_kva, null: false
      t.string :tariff_type, null: false
      t.decimal :yearly_kwh
      t.decimal :yearly_kwh_peak
      t.decimal :yearly_kwh_off_peak
      t.timestamps
    end

    create_table :contracts do |t|
      t.references :home, null: false, foreign_key: { on_delete: :cascade }, index: { unique: true }
      t.references :offer, foreign_key: true, comment: "Null when the prices were typed in"
      t.decimal :power_per_day, null: false
      t.decimal :flat_per_kwh
      t.decimal :peak_per_kwh
      t.decimal :off_peak_per_kwh
      %i[mandatory_services_per_year discount_per_year power_discount energy_discount discount_per_kwh].each do |column|
        t.decimal column, null: false, default: 0
      end
      t.timestamps
    end
  end
end
