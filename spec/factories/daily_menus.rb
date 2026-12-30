FactoryBot.define do
  factory :daily_menu do
    served_on { Date.current }
    bento
    max_quantity { 30 }
  end
end
