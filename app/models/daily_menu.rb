class DailyMenu < ApplicationRecord
  # 締切は提供日当日のこの時刻。ちょうどは受け付ける
  DEADLINE_HOUR = 10
  # 注文できる提供日は、今日からこの日数先まで
  ORDERABLE_DAYS_AHEAD = 14

  belongs_to :bento
  # 注文が1件でもあれば削除できない。キャンセル済みの注文も数える（課題 3-7）
  has_many :orders, dependent: :restrict_with_error

  validates :served_on, presence: true
  validates :max_quantity, presence: true,
                           numericality: { only_integer: true, greater_than_or_equal_to: 0, less_than_or_equal_to: 1000,
                                           allow_blank: true }
  # 提供日の範囲は登録のときだけ、販売中かどうかは弁当を選んだときだけ確かめる。
  # 過ぎた日の献立や非販売になった献立を、あとで更新できるようにする
  validate :served_on_must_be_registrable, on: :create
  validate :bento_must_not_change_when_ordered, on: :update, if: :will_save_change_to_bento_id?
  validate :bento_must_be_on_sale, if: :will_save_change_to_bento_id?
  # ほかのエラーがあるかを見るので、最後に確かめる
  validate :bento_type_must_be_unique_on_served_on

  scope :of_type, ->(bento_type) { joins(:bento).where(bentos: { bento_type: bento_type }) }

  # 献立を登録できる提供日（今日から翌月末まで）
  def self.registrable_dates
    Date.current..Date.current.next_month.end_of_month
  end

  # 手動で注文できる提供日
  def self.orderable_dates
    Date.current..(Date.current + ORDERABLE_DAYS_AHEAD)
  end

  def self.deadline_on(date)
    date.in_time_zone.change(hour: DEADLINE_HOUR)
  end

  def deadline_passed?
    Time.current > self.class.deadline_on(served_on)
  end

  # 手動の注文を受け付けられる残り。定期注文は上限を超えて作るので、0未満は0にする
  # ordered_quantity: 一覧のようにまとめて数えたときに渡す
  def remaining(ordered_quantity = orders.not_canceled.sum(:quantity))
    [ max_quantity - ordered_quantity, 0 ].max
  end

  # 注文が1件でもあるか。キャンセル済みの注文も数える
  def ordered?
    orders.exists?
  end

  # 保存されている弁当。検証に失敗したときは、選んだ弁当ではなく、今の弁当を返す
  def saved_bento
    Bento.find(bento_id_in_database)
  end

  private

  def served_on_must_be_registrable
    return if served_on.nil? || self.class.registrable_dates.cover?(served_on)

    errors.add(:served_on, :not_registrable)
  end

  # 注文は弁当を献立から辿るので、変えると、利用者が頼んだ弁当があとから変わる
  def bento_must_not_change_when_ordered
    return unless ordered?

    # 弁当の欄を出さない画面なので、「入力してください」などは出さず、この1件だけにする
    errors.delete(:bento)
    errors.add(:bento, :used_in_orders)
  end

  def bento_must_be_on_sale
    return if errors.include?(:bento)

    errors.add(:bento, :off_sale) unless bento.on_sale
  end

  # DB の制約はなく、モデルの検証だけで守る（ADR-0027）
  def bento_type_must_be_unique_on_served_on
    # 1つの欄に出るエラーは1件にする
    return if errors.include?(:served_on) || errors.include?(:bento)

    others = self.class.where(served_on: served_on).where.not(id: id)
    errors.add(:bento, :same_type_taken) if others.of_type(bento.bento_type).exists?
  end
end
