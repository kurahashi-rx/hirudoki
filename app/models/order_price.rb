# 注文の金額の計算。テーブルを持たず、計算するだけ（ADR-0025）
class OrderPrice
  # 消費税率（%）。税率はここだけに書く。作成済みの注文の合計は保存してあるので、変えても変わらない
  TAX_RATE_PERCENT = 8

  def initialize(unit_price:, quantity:, unit_discount: 0)
    @unit_price = unit_price
    @unit_discount = unit_discount
    @quantity = quantity
  end

  # 割引で単価が0未満になるときは0円にする
  def subtotal
    [ @unit_price - @unit_discount, 0 ].max * @quantity
  end

  # 整数の割り算なので、1円未満は切り捨てになる
  def tax
    subtotal * TAX_RATE_PERCENT / 100
  end

  def total
    subtotal + tax
  end
end
