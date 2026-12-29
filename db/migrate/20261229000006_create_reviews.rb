class CreateReviews < ActiveRecord::Migration[8.1]
  def change
    create_table :reviews do |t|
      t.references :order, null: false, foreign_key: true, index: { unique: true }
      t.integer :rating, null: false
      t.text :comment

      t.timestamps

      t.check_constraint "rating BETWEEN 1 AND 5", name: "reviews_rating_valid"
    end
  end
end
