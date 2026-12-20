class CreateBentos < ActiveRecord::Migration[8.1]
  def change
    create_table :bentos do |t|
      t.string :name, null: false
      t.text :description
      t.string :bento_type, null: false
      t.integer :price, null: false
      t.boolean :on_sale, null: false, default: true
      t.integer :position, null: false

      t.timestamps

      t.check_constraint "price >= 0", name: "bentos_price_non_negative"
      t.check_constraint "bento_type IN ('japanese', 'western', 'chinese', 'healthy')", name: "bentos_bento_type_valid"
    end
  end
end
