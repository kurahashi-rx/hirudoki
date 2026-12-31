require "rails_helper"

RSpec.describe "注文", :aggregate_failures, type: :system do
  before do
    travel_to Time.zone.local(2027, 1, 5, 9, 0)
    create(:delivery_area, name: "渋谷区神南")
    sign_in_as_user(user)
  end

  let(:user) { create(:user) }
  let!(:daily_menu) { create(:daily_menu) }

  def amounts
    all("dl[data-order-price-target=amount] dd", visible: true).map(&:text)
  end

  # 画面が移るのを待ってから次の「注文する」を押す（どの画面にも同じ文言がある）
  def open_order_from_mypage
    click_link "注文する"
    expect(page).to have_css("header h1", text: "献立一覧")
    click_link "注文する"
  end

  def submit_order
    select "渋谷区神南", from: "配達エリア"
    fill_in "配達先住所", with: "1-2-3"
    click_button "注文する"
  end

  it "マイページから献立を選んで注文し、マイページへ戻る" do
    open_order_from_mypage
    submit_order

    expect(page).to have_css("[role=status]", text: "注文しました").and have_current_path(mypage_path)
    expect(Order.sole).to have_attributes(user_id: user.id, quantity: 1, total_price: 734)
  end

  it "個数を変えると、金額が切り替わる" do
    visit new_order_path(daily_menu_id: daily_menu.id)
    expect(amounts).to eq([ "680円", "54円", "734円" ])

    select "3個", from: "個数"

    expect(amounts).to eq([ "2,040円", "163円", "2,203円" ])
  end

  it "入力に誤りがあれば、項目ごとに出す" do
    visit new_order_path(daily_menu_id: daily_menu.id)

    click_button "注文する"

    expect(page).to have_text("2件の入力に誤りがあります")
    expect(page).to have_text("配達エリアを入力してください").and have_text("配達先住所を入力してください")
  end

  it "注文できないときは、理由と戻り先だけを出す" do
    create(:order, user: user, daily_menu: daily_menu, quantity: 3)

    visit new_order_path(daily_menu_id: daily_menu.id)

    expect(page).to have_text("1月5日（火）は、もう3個注文しています")
    expect(page).to have_link("献立一覧へ戻る").and have_link("マイページで注文を確かめる")
    expect(page).to have_no_css("select")
  end
end
