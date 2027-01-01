FactoryBot.define do
  factory :recurring_order do
    user
    weekday { 1 }
    bento_type { "japanese" }
    quantity { 1 }
    delivery_area
    delivery_address { "1-2-3 ○○ビル 4階" }

    trait :inactive do
      active { false }
    end
  end
end
