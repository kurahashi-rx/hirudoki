class DeliveryArea < ApplicationRecord
  # ハイフンとして入力されやすい記号（ADR-0021）
  HYPHENS = /[\u002D\uFF0D\u2212\u2010\u30FC]/
  # strip は全角の空白を取り除かないので、[[:space:]] を使う
  SURROUNDING_SPACES = /\A[[:space:]]+|[[:space:]]+\z/

  # 使われているエリアは削除できない（課題 3-7）。キャンセル済みの注文と、無効の定期注文設定も数える
  has_many :orders, dependent: :restrict_with_error
  has_many :recurring_orders, dependent: :restrict_with_error

  normalizes :postal_code, with: ->(postal_code) {
    postal_code.tr("０-９", "0-9").gsub(HYPHENS, "").gsub(SURROUNDING_SPACES, "")
  }

  validates :name, presence: true, length: { maximum: 50 }
  validates :postal_code, presence: true,
                          format: { with: /\A[0-9]{7}\z/, allow_blank: true },
                          uniqueness: { allow_blank: true }
  # 空文字は nil になり、DB の NOT NULL 違反で 500 になるので、検証で弾く
  validates :active, inclusion: { in: [ true, false ] }

  scope :ordered, -> { order(:postal_code) }
  scope :active, -> { where(active: true) }
  # 削除できるエリア
  scope :unused, -> { where.missing(:orders, :recurring_orders) }

  # 画面に出す郵便番号（〒150-0041）
  def postal_code_text
    "〒#{postal_code[0, 3]}-#{postal_code[3, 4]}"
  end
end
