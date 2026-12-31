require "rails_helper"

RSpec.describe "管理者の注文一覧", :aggregate_failures, type: :system do
  before do
    travel_to Time.zone.local(2027, 1, 5, 9, 0)
    sign_in_as_admin(create(:admin))
  end

  let(:user) { create(:user, name: "山田太郎") }
  let(:area) { create(:delivery_area) }

  it "カードに、提供日、ステータス、氏名、弁当名、個数を出し、押せない（R11）" do
    create(:order, user: user, delivery_area: area, quantity: 2)
    visit admin_orders_path

    expect(page).to have_css("main li", text: /1月5日（火）\s*注文済\s*山田太郎\s*鮭の塩焼き弁当　2個/)
    expect(page).to have_no_css("main li a").and have_no_css("main li", text: "定期注文")
  end

  it "定期注文から生成した注文には「定期注文」を出す（R11）" do
    create(:order, user: user, delivery_area: area,
                   recurring_order_id: insert_recurring_order(user: user, delivery_area: area))

    visit admin_orders_path

    expect(page).to have_css("main li", text: "定期注文")
  end

  it "管理メニューの「注文」で一覧へ移り、今いる場所にする（R15）" do
    visit admin_bentos_path
    find("summary[aria-label=メニュー]").click
    expect(page).to have_css("header nav a:last-child", exact_text: "注文")
    click_link "注文"

    expect(page).to have_css("header h1", text: "注文一覧").and have_current_path(admin_orders_path)
  end
end
