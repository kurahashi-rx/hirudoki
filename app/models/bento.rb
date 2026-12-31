class Bento < ApplicationRecord
  # 注文は献立を通して弁当を指すので、献立を確かめれば、注文のある弁当も削除できない（課題 3-7）
  has_many :daily_menus, dependent: :restrict_with_error

  # 未選択は presence の「入力してください」だけを出すので、enum の検証は空を通す
  enum :bento_type, { japanese: "japanese", western: "western", chinese: "chinese", healthy: "healthy" },
       validate: { allow_blank: true }

  # ブラウザは改行を CRLF で送る。2文字と数えないように、LF にそろえてから検証する
  normalizes :description, with: ->(description) { description.gsub("\r\n", "\n") }

  validates :name, presence: true, length: { maximum: 50 }
  validates :description, length: { maximum: 500 }
  validates :bento_type, presence: true
  validates :price, presence: true,
                    numericality: { only_integer: true, greater_than_or_equal_to: 0, less_than_or_equal_to: 100_000,
                                    allow_blank: true }
  validates :position, presence: true,
                       numericality: { only_integer: true, greater_than_or_equal_to: 1, less_than_or_equal_to: 100_000,
                                       allow_blank: true }
  # 空文字は nil になり、DB の NOT NULL 違反で 500 になるので、検証で弾く
  validates :on_sale, inclusion: { in: [ true, false ] }
  # 献立を保存せずにタイプが変わると、同じ日に同じタイプが2件になりうる（ADR-0027）
  validate :bento_type_must_not_change_when_used, on: :update

  scope :ordered, -> { order(:position, :id) }
  scope :on_sale, -> { where(on_sale: true) }

  # 画面に出す弁当タイプの表示名
  def bento_type_text
    self.class.human_attribute_name("bento_types.#{bento_type}")
  end

  private

  def bento_type_must_not_change_when_used
    # 空や4つ以外の値は、ほかの検証のエラー1件だけにする
    return if errors.include?(:bento_type) || !will_save_change_to_bento_type?

    errors.add(:bento_type, :used_in_daily_menus) if daily_menus.exists?
  end
end
