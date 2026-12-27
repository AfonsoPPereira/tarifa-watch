class AddServicesAndDiscountsToOffers < ActiveRecord::Migration[8.1]
  COLUMNS = %i[mandatory_services_per_year discount_per_year power_discount energy_discount discount_per_kwh].freeze

  def up
    change_table :offers do |t|
      COLUMNS.each { |column| t.decimal column, null: false, default: 0 }
    end

    # Stored offers lack the new values. Forgetting the checksums lets the same
    # file be imported again to fill them in.
    execute "UPDATE import_runs SET checksum = NULL"
  end

  def down
    remove_columns :offers, *COLUMNS
  end
end
