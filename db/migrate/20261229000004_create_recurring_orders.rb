class CreateRecurringOrders < ActiveRecord::Migration[8.1]
  def change
    create_table :recurring_orders do |t|
      t.references :user, null: false, foreign_key: true, index: false
      t.integer :weekday, null: false
      t.string :bento_type, null: false
      t.integer :quantity, null: false
      t.references :delivery_area, null: false, foreign_key: true
      t.string :delivery_address, null: false
      t.boolean :active, null: false, default: true

      t.timestamps

      t.index [ :user_id, :weekday ], unique: true
      t.check_constraint "weekday BETWEEN 1 AND 5", name: "recurring_orders_weekday_valid"
      t.check_constraint "quantity BETWEEN 1 AND 3", name: "recurring_orders_quantity_valid"
      t.check_constraint "bento_type IN ('japanese', 'western', 'chinese', 'healthy')", name: "recurring_orders_bento_type_valid"
    end
  end
end
