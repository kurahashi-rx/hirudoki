# ログインするアカウント（管理者と利用者）に共通の項目（ADR-0003・0017）
module Account
  extend ActiveSupport::Concern

  included do
    has_secure_password

    normalizes :email, with: ->(email) { email.strip.downcase }

    validates :name, presence: true, length: { maximum: 50 }
    # 上限は、長すぎる値が一意インデックスに入らず 500 になるのを防ぐ
    validates :email, presence: true, length: { maximum: 254 },
                      format: { with: URI::MailTo::EMAIL_REGEXP, allow_blank: true }, uniqueness: true
    validates :password, length: { minimum: 8 }, allow_nil: true
  end
end
