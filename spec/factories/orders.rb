FactoryBot.define do
  factory :order do
    user
    daily_menu
    delivery_area
    quantity { 1 }
    delivery_address { "1-2-3 ○○ビル 4階" }
    unit_price { 680 }
    unit_discount { 0 }
    total_price { 734 }
  end
end
