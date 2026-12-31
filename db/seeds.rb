# This file should ensure the existence of records required to run the application in every environment (production,
# development, test). The code here should be idempotent so that it can be executed at any point in every environment.
# The data can then be loaded with the bin/rails db:seed command (or created alongside the database with db:setup).
#
# Example:
#
#   ["Action", "Comedy", "Drama", "Horror"].each do |genre_name|
#     MovieGenre.find_or_create_by!(name: genre_name)
#   end

# 管理者。画面からは作らないので、ここで用意する（提出時に README で渡すテスト用の値）
Admin.find_or_create_by!(email: "admin@example.com") do |admin|
  admin.name = "管理者"
  admin.password = "pSUx1@mGpxI44F"
end

# テスト用の利用者（提出時に README で渡す）
User.find_or_create_by!(email: "user@example.com") do |user|
  user.name = "山田太郎"
  user.phone_number = "09012345678"
  user.password = "kT7#qWm2vRz9Ld"
  user.password_confirmation = user.password
end

# 弁当（ワイヤフレームの5件）。名前で探すので、何度流しても増えない
[
  { name: "鮭の塩焼き弁当", price: 680, bento_type: "japanese", position: 1, on_sale: true,
    description: "焼き鮭、だし巻き卵、ひじき煮。" },
  { name: "ハンバーグ弁当", price: 750, bento_type: "western", position: 2, on_sale: true,
    description: "デミグラスソースのハンバーグとポテトサラダ。" },
  { name: "油淋鶏弁当", price: 720, bento_type: "chinese", position: 3, on_sale: true,
    description: "香味だれの油淋鶏と青菜炒め。" },
  { name: "蒸し鶏と雑穀米弁当", price: 690, bento_type: "healthy", position: 4, on_sale: true,
    description: "蒸し鶏、温野菜、雑穀米。" },
  { name: "酢豚弁当", price: 700, bento_type: "chinese", position: 5, on_sale: false,
    description: "黒酢の酢豚。" }
].each do |attributes|
  Bento.find_or_create_by!(name: attributes[:name]) do |bento|
    bento.assign_attributes(attributes)
  end
end

# 配達エリア。郵便番号（一意）で探すので、何度流しても増えない
[
  { name: "渋谷区神南", postal_code: "1500041", active: true },
  { name: "渋谷区宇田川町", postal_code: "1500042", active: true },
  { name: "港区南青山", postal_code: "1070062", active: false }
].each do |attributes|
  DeliveryArea.find_or_create_by!(postal_code: attributes[:postal_code]) do |delivery_area|
    delivery_area.assign_attributes(attributes)
  end
end

# 日別献立。流した日から翌月末まで、毎日4タイプを1件ずつ。その日にそのタイプの献立があれば作らない
dates = DailyMenu.registrable_dates
registered = DailyMenu.where(served_on: dates).joins(:bento).pluck(:served_on, "bentos.bento_type").to_set
# 弁当は、タイプごとの販売中のうち表示順が最初のもの。なければ、そのタイプは作らない
bentos = Bento.bento_types.keys.filter_map { |type| Bento.on_sale.where(bento_type: type).ordered.first }
dates.each do |date|
  bentos.each do |bento|
    next if registered.include?([ date, bento.bento_type ])

    DailyMenu.create!(served_on: date, bento: bento, max_quantity: 30)
  end
end
