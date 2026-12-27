class CreateOfferCatalog < ActiveRecord::Migration[8.1]
  def change
    create_table :suppliers do |t|
      t.string :code, null: false, index: { unique: true }
      t.string :name, null: false
      t.timestamps
    end

    create_table :offers do |t|
      t.references :supplier, null: false, foreign_key: true
      t.string :external_code, null: false, index: { unique: true }
      t.string :name, null: false
      t.boolean :indexed, null: false
      t.boolean :new_customer_discount, null: false
      t.date :starts_on
      t.date :ends_on
      t.timestamps
    end

    create_table :offer_prices do |t|
      t.references :offer, null: false, foreign_key: true
      t.decimal :contracted_power_kva, null: false
      t.string :tariff_type, null: false
      # No precision limit: ERSE publishes up to 15 decimal places, and a rounded
      # price would look like a price change on every import.
      t.decimal :power_per_day, null: false
      t.decimal :flat_per_kwh
      t.decimal :peak_per_kwh
      t.decimal :mid_per_kwh
      t.decimal :off_peak_per_kwh
      t.date :valid_from, null: false
      t.date :valid_to, comment: "Exclusive. Null while the price is current"
      t.timestamps

      t.index [ :offer_id, :contracted_power_kva, :tariff_type ],
        unique: true, where: "valid_to IS NULL", name: "index_offer_prices_on_current_price"
      t.check_constraint "valid_to >= valid_from", name: "offer_prices_valid_period"
      t.check_constraint <<~SQL.squish, name: "offer_prices_energy_matches_tariff"
        CASE tariff_type
          WHEN 'flat' THEN num_nulls(flat_per_kwh) = 0 AND num_nonnulls(peak_per_kwh, mid_per_kwh, off_peak_per_kwh) = 0
          WHEN 'two_period' THEN num_nulls(peak_per_kwh, off_peak_per_kwh) = 0 AND num_nonnulls(flat_per_kwh, mid_per_kwh) = 0
          WHEN 'three_period' THEN num_nulls(peak_per_kwh, mid_per_kwh, off_peak_per_kwh) = 0 AND num_nonnulls(flat_per_kwh) = 0
          ELSE false
        END
      SQL
    end

    create_table :import_runs do |t|
      t.string :status, null: false
      t.string :checksum
      t.integer :offers_count
      t.integer :prices_count
      t.text :error
      t.datetime :started_at, null: false, index: true
      t.datetime :finished_at
      t.timestamps
    end
  end
end
