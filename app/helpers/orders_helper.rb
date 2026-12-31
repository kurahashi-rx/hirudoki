module OrdersHelper
  # 個数のエラーの文。上限を超えたときの文はそれだけで意味が通るので、項目名を付けない
  def quantity_error_messages(order)
    order.errors.where(:quantity).map do |error|
      %i[over_remaining over_daily_limit].include?(error.type) ? error.message : error.full_message
    end
  end
end
