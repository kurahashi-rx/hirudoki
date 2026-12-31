# 定期注文設定のモデルは M6 で作るので、定期注文から生成した注文のスペックでは、設定の行を直接入れる
module RecurringOrderHelper
  def insert_recurring_order(user:, delivery_area:)
    ActiveRecord::Base.connection.insert(ActiveRecord::Base.sanitize_sql([ <<~SQL, user.id, delivery_area.id ]))
      INSERT INTO recurring_orders
        (user_id, weekday, bento_type, quantity, delivery_area_id, delivery_address, created_at, updated_at)
      VALUES (?, 1, 'japanese', 1, ?, '1-2-3', now(), now())
    SQL
  end
end

RSpec.configure do |config|
  config.include RecurringOrderHelper
end
