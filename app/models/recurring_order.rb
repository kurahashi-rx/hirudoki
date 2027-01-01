# 定期注文設定。今は、配達エリアを削除してよいかを確かめるための関連だけを持つ。検証などは画面を作るとき（M6）に足す
class RecurringOrder < ApplicationRecord
  belongs_to :user
  belongs_to :delivery_area
end
