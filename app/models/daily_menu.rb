class DailyMenu < ApplicationRecord
  belongs_to :bento

  validates :served_on, presence: true
  validates :max_quantity, presence: true,
                           numericality: { only_integer: true, greater_than_or_equal_to: 0, less_than_or_equal_to: 1000,
                                           allow_blank: true }
  # 提供日の範囲と販売中かどうかは登録のときだけ確かめる。非販売になった献立や過ぎた日の献立を、あとで更新できるようにする
  validate :served_on_must_be_registrable, :bento_must_be_on_sale, on: :create
  # ほかのエラーがあるかを見るので、最後に確かめる
  validate :bento_type_must_be_unique_on_served_on

  scope :of_type, ->(bento_type) { joins(:bento).where(bentos: { bento_type: bento_type }) }

  # 献立を登録できる提供日（今日から翌月末まで）
  def self.registrable_dates
    Date.current..Date.current.next_month.end_of_month
  end

  private

  def served_on_must_be_registrable
    return if served_on.nil? || self.class.registrable_dates.cover?(served_on)

    errors.add(:served_on, :not_registrable)
  end

  def bento_must_be_on_sale
    errors.add(:bento, :off_sale) if bento && !bento.on_sale
  end

  # DB の制約はなく、モデルの検証だけで守る（ADR-0027）
  def bento_type_must_be_unique_on_served_on
    # 1つの欄に出るエラーは1件にする
    return if errors.include?(:served_on) || errors.include?(:bento)

    others = self.class.where(served_on: served_on).where.not(id: id)
    errors.add(:bento, :same_type_taken) if others.of_type(bento.bento_type).exists?
  end
end
