class Bento < ApplicationRecord
  # 主なブラウザがそのまま表示でき、スクリプトを含められない形式
  IMAGE_TYPES = %w[image/jpeg image/png image/webp].freeze
  IMAGE_MAX_SIZE = 10.megabytes

  # 注文は献立を通して弁当を指すので、献立を確かめれば、注文のある弁当も削除できない（課題 3-7）
  has_many :daily_menus, dependent: :restrict_with_error

  # 弁当を削除したときと差し替えたときは、古い画像も消える
  has_one_attached :image do |attachable|
    attachable.variant :thumb, resize_to_fill: [ 176, 176 ]
    attachable.variant :large, resize_to_limit: [ 896, 896 ]
  end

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
  # 新しくファイルを選んだときだけ確かめる。保存済みの画像が原因で、販売切替などが失敗しないようにする
  validate :image_must_be_acceptable, if: -> { attachment_changes["image"] }

  scope :ordered, -> { order(:position, :id) }
  scope :on_sale, -> { where(on_sale: true) }

  # 画面に出す弁当タイプの表示名
  def bento_type_text
    self.class.human_attribute_name("bento_types.#{bento_type}")
  end

  # 保存されている画像。検証に失敗したときは、選んだ未保存の画像ではなく、今の画像を返す
  def saved_image
    return image unless attachment_changes["image"]

    self.class.find(id).image if persisted?
  end

  private

  # 1つのファイルに出すエラーは1件にする
  def image_must_be_acceptable
    change = attachment_changes["image"]

    if !change.blob.content_type.in?(IMAGE_TYPES)
      errors.add(:image, :invalid_type)
    elsif change.blob.byte_size > IMAGE_MAX_SIZE
      errors.add(:image, :too_large)
    elsif !readable_image?(change.attachable.path)
      errors.add(:image, :unreadable)
    end
  end

  # 種類の判定はファイル名にも頼るので、画像として開けるかも確かめる
  def readable_image?(path)
    require "vips"
    Vips::Image.new_from_buffer(File.binread(path), "")
    true
  rescue Vips::Error
    false
  end

  def bento_type_must_not_change_when_used
    # 空や4つ以外の値は、ほかの検証のエラー1件だけにする
    return if errors.include?(:bento_type) || !will_save_change_to_bento_type?

    errors.add(:bento_type, :used_in_daily_menus) if daily_menus.exists?
  end
end
