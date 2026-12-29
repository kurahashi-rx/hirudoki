class CreateDailyMenus < ActiveRecord::Migration[8.1]
  def change
    create_table :daily_menus do |t|
      t.date :served_on, null: false
      t.references :bento, null: false, foreign_key: true
      t.integer :max_quantity, null: false

      t.timestamps

      t.index [ :served_on, :bento_id ], unique: true
      t.check_constraint "max_quantity >= 0", name: "daily_menus_max_quantity_non_negative"
    end
  end
end
