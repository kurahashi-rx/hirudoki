FactoryBot.define do
  factory :delivery_area do
    name { "渋谷区神南" }
    # 一意なので連番にする。7桁の数字
    sequence(:postal_code) { |n| format("%07d", n) }

    trait :inactive do
      active { false }
    end
  end
end
