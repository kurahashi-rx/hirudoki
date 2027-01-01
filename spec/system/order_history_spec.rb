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
    create_order(recurring_order_id: create(:recurring_order, user: user, delivery_area: area).id)

    visit mypage_path

    expect(page).to have_css("main li", text: "定期注文")
  end

  it "注文の画面では、メニューの「献立」だけを今いる場所にする（R15）" do
    visit new_order_path(daily_menu_id: daily_menu.id)
    find("summary[aria-label=メニュー]").click

    expect(page).to have_css("header nav a[aria-current]", count: 1).and have_css("a[aria-current]", text: "献立")
  end

  describe "注文の詳細" do
    def detail_rows
      all("main dl > div").map { |row| row.all("dt, dd").map(&:text) }
    end

    let(:expected_rows) do
      [ [ "ステータス", "注文済" ], [ "提供日", "1月5日（火）" ], [ "弁当", "鮭の塩焼き弁当" ], [ "個数", "2個" ],
        [ "単価", "680円（税抜）" ], [ "合計", "1,468円（税込）" ], [ "配達エリア", "渋谷区神南" ],
        [ "配達先住所", "1-2-3 ○○ビル 4階" ] ]
    end

    it "カードを押すと詳細へ移り、注文の内容を出す（R4・R6）" do
      order = create_order(quantity: 2, total_price: 1468)
      visit mypage_path

      find("main li a").click

      expect(page).to have_css("header h1", text: "注文の詳細").and have_current_path(order_path(order))
      expect(detail_rows).to eq(expected_rows)
    end

    it "配達エリアが無効、弁当が非販売になっても、名前を出す（R6）" do
      order = create_order
      area.update!(active: false)
      bento.update!(on_sale: false)

      visit order_path(order)

      expect(page).to have_text("渋谷区神南").and have_text("鮭の塩焼き弁当")
    end

    it "「マイページへ戻る」で戻れて、メニューは「マイページ」を今いる場所にする（R6・R15）" do
      visit order_path(create_order)
      find("summary[aria-label=メニュー]").click
      expect(page).to have_css("header nav a[aria-current]", count: 1).and have_css("a[aria-current]", text: "マイページ")

      click_link "マイページへ戻る"

      expect(page).to have_current_path(mypage_path)
    end
  end
end
