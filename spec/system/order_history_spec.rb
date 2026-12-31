require "rails_helper"

RSpec.describe "注文履歴", :aggregate_failures, type: :system do
  before do
    travel_to Time.zone.local(2027, 1, 5, 9, 0)
    sign_in_as_user(user)
  end

  let(:user) { create(:user) }
  let(:area) { create(:delivery_area, name: "渋谷区神南") }
  let(:bento) { create(:bento, name: "鮭の塩焼き弁当") }
  let(:daily_menu) { create(:daily_menu, bento: bento) }

  def create_order(**attributes)
    create(:order, user: user, daily_menu: daily_menu, delivery_area: area, **attributes)
  end

  it "マイページのカードに、提供日、ステータス、弁当名、個数、控えた合計を出す（R4）" do
    create_order(quantity: 2, total_price: 1468)
    bento.update!(price: 999, on_sale: false)
    visit mypage_path

    expect(page).to have_css("main li", text: /1月5日（火）\s*注文済\s*鮭の塩焼き弁当　2個\s*1,468円（税込）/)
    expect(page).to have_css("h2", text: "注文履歴").and have_no_css("main li", text: "定期注文")
  end

  it "定期注文から生成した注文には「定期注文」を出す（R4）" do
    create_order(recurring_order_id: insert_recurring_order(user: user, delivery_area: area))

    visit mypage_path

    expect(page).to have_css("main li", text: "定期注文")
  end
end
