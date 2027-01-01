require "rails_helper"

RSpec.describe "管理者の注文一覧", :aggregate_failures, type: :system do
  before do
    travel_to Time.zone.local(2027, 1, 5, 9, 0)
    sign_in_as_admin(create(:admin))
  end

  def open_menu
    find("summary[aria-label=メニュー]").click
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
                   recurring_order_id: create(:recurring_order, user: user, delivery_area: area).id)

    visit admin_orders_path

    expect(page).to have_css("main li", text: "定期注文")
  end

  it "管理メニューの「注文」で一覧へ移る（R15）" do
    visit admin_bentos_path
    open_menu
    expect(all("header nav a").map(&:text)).to eq([ "弁当", "配達エリア", "献立", "注文" ])
    click_link "注文"
    expect(page).to have_css("header h1", text: "注文一覧").and have_current_path(admin_orders_path)
  end

  it "一覧では、管理メニューの「注文」だけを今いる場所にする（R15）" do
    visit admin_orders_path
    open_menu

    expect(page).to have_css("header nav a[aria-current]", count: 1).and have_css("a[aria-current=page]", text: "注文")
  end
end
