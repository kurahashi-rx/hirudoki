class User < ApplicationRecord
  include Account

  has_many :orders

  # 郵便番号と同じそろえ方（ADR-0021）に加えて、途中の空白も取り除く
  normalizes :phone_number, with: ->(phone_number) {
    phone_number.tr("０-９", "0-9").gsub(DeliveryArea::HYPHENS, "").gsub(/[[:space:]]/, "")
  }

  validates :phone_number, presence: true, format: { with: /\A0[0-9]{9,10}\z/, allow_blank: true }
  validate :password_confirmation_must_match, on: :create

  private

  # has_secure_password は、確認の欄が送られないときと、パスワードが空白だけのときに照合を飛ばすので、ここで確かめる。
  # 空白だけのパスワードも通すので、blank? ではなく empty? で判定する
  def password_confirmation_must_match
    if password_confirmation.to_s.empty?
      errors.delete(:password_confirmation)
      errors.add(:password_confirmation, :blank)
    elsif password && password != password_confirmation && !errors.include?(:password_confirmation)
      errors.add(:password_confirmation, :confirmation, attribute: self.class.human_attribute_name(:password))
    end
  end
end
