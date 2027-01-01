class Order < ApplicationRecord
  # 1人が同じ提供日に注文できる個数（キャンセル済みを除く）
  MAX_QUANTITY_PER_DAY = 3

  belongs_to :user
  belongs_to :daily_menu
  belongs_to :delivery_area

  # 注文の画面で見ていた弁当の ID。画面を開いたあとに献立の弁当が変わったことに気づくために使う
  attr_accessor :seen_bento_id

  enum :status, { ordered: "ordered", received: "received", canceled: "canceled" }, validate: true

  validates :quantity, presence: true,
                       numericality: { only_integer: true, greater_than_or_equal_to: 1,
                                       less_than_or_equal_to: MAX_QUANTITY_PER_DAY, allow_blank: true }
  validates :delivery_address, presence: true, length: { maximum: 200 }
  # 手動の注文だけの条件。定期注文の生成は残数を見ないので、いつも成り立つ条件と分ける
  validate :delivery_area_must_be_active, :daily_menu_must_be_orderable, on: :manual_order

  # 一覧の並び。提供日の新しい順、同じ提供日は作成の新しい順
  scope :recent_first, -> { joins(:daily_menu).order(daily_menus: { served_on: :desc }, created_at: :desc, id: :desc) }

  # 画面に出すステータスの表示名
  def status_text
    self.class.human_attribute_name("statuses.#{status}")
  end

  # 手動の注文。同時に送られても残数と1日の合計を超えないように、行をロックしてから確かめる。
  # 利用者の行は、同じ日の別の弁当への同時注文を止める
  def place
    transaction do
      user.lock!
      daily_menu.lock!
      record_prices
      save(context: :manual_order)
    end
  end

  # 1個も注文できない理由。注文できるなら nil。上の条件から順に見る
  def unorderable_reason
    if !daily_menu.bento.on_sale? then :off_sale
    elsif daily_menu.deadline_passed? then :deadline_passed
    elsif daily_menu.served_on > DailyMenu.orderable_dates.last then :too_far_ahead
    elsif daily_menu.remaining.zero? then :sold_out
    elsif quantity_left_on_day.zero? then :daily_limit_reached
    end
  end

  # 1個も注文できなければ、理由をエラーに足して false を返す
  def check_orderable
    reason = unorderable_reason
    errors.add(:base, reason, date: I18n.l(daily_menu.served_on, format: :month_day_weekday)) if reason
    reason.nil?
  end

  # 今注文できる個数の上限
  def max_orderable_quantity
    [ daily_menu.remaining, quantity_left_on_day ].min
  end

  private

  def record_prices
    self.unit_price = daily_menu.bento.price
    self.unit_discount = 0
    # 個数がおかしいときは保存しないので、0個として計算する
    self.total_price = OrderPrice.new(unit_price: unit_price, unit_discount: unit_discount, quantity: quantity.to_i).total
  end

  # この利用者が、同じ提供日にあと何個注文できるか
  def quantity_left_on_day
    ordered = user.orders.not_canceled.joins(:daily_menu)
                  .where(daily_menus: { served_on: daily_menu.served_on }).sum(:quantity)
    [ MAX_QUANTITY_PER_DAY - ordered, 0 ].max
  end

  def delivery_area_must_be_active
    errors.add(:delivery_area, :inactive) if delivery_area && !delivery_area.active?
  end

  def daily_menu_must_be_orderable
    return unless daily_menu
    # 見ていたものと違う弁当の注文が入るのを防ぐ
    return errors.add(:base, :menu_changed) if seen_bento_id.to_s != daily_menu.bento_id.to_s

    quantity_must_be_within_limits if check_orderable && !errors.include?(:quantity)
  end

  def quantity_must_be_within_limits
    if quantity > daily_menu.remaining
      errors.add(:quantity, :over_remaining, count: daily_menu.remaining)
    elsif quantity > quantity_left_on_day
      errors.add(:quantity, :over_daily_limit, count: quantity_left_on_day)
    end
  end
end
