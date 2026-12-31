FactoryBot.define do
  factory :user do
    name { "山田太郎" }
    sequence(:email) { |n| "user#{n}@example.com" }
    phone_number { "09012345678" }
    password { "password123" }
    password_confirmation { password }
  end
end
