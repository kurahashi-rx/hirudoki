FactoryBot.define do
  factory :bento do
    name { "鮭の塩焼き弁当" }
    bento_type { "japanese" }
    price { 680 }
    sequence(:position) { |n| n }

    trait :off_sale do
      on_sale { false }
    end

    trait :western do
      bento_type { "western" }
    end

    trait :chinese do
      bento_type { "chinese" }
    end

    trait :healthy do
      bento_type { "healthy" }
    end
  end
end
