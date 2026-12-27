class AddRestrictionsToOffers < ActiveRecord::Migration[8.1]
  def up
    change_table :offers do |t|
      t.boolean :restricted, null: false, default: false
      t.text :restrictions, comment: "Who can join, in the supplier's words. Can be null when restricted"
    end

    # Lets the same file be imported again to fill in the new columns.
    execute "UPDATE import_runs SET checksum = NULL"
  end

  def down
    remove_columns :offers, :restricted, :restrictions
  end
end
