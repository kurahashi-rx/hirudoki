require "rails_helper"

RSpec.describe "献立一覧", :aggregate_failures, type: :system do
  before { travel_to Time.zone.local(2027, 1, 5, 9, 0) }

  def card_names
    all("main li h3").map(&:text)
  end

  def menu(name, *traits, date: Date.new(2027, 1, 5), max_quantity: 30, **attributes)
    bento = create(:bento, *traits, name: name, **attributes)
    create(:daily_menu, bento: bento, served_on: date, max_quantity: max_quantity)
  end

  describe "タイプ" do
    before do
      menu("蒸し鶏弁当", :healthy)
      menu("ハンバーグ弁当", :western, price: 1750)
      menu("鮭弁当")
      menu("酢豚弁当", :chinese).bento.update!(on_sale: false)
      visit menus_path
    end

    it "販売中の弁当の献立を、タイプの順に出す" do
      expect(page).to have_css("header h1", text: "献立一覧")
      expect(card_names).to eq([ "鮭弁当", "ハンバーグ弁当", "蒸し鶏弁当" ])
    end

    it "価格、タイプ、残数、画像の枠を出す" do
      card = find("main li", text: "ハンバーグ弁当")

      expect(card).to have_text("洋食").and have_text("1,750円（税抜）").and have_text("残り 30個").and have_text("画像")
    end

    it "タイプで絞り込む" do
      click_link "洋食"

      expect(page).to have_css("a[aria-current]", exact_text: "洋食")
      expect(card_names).to eq([ "ハンバーグ弁当" ])
    end

    it "そのタイプの献立がなければ、そのことを出す" do
      click_link "中華"

      expect(page).to have_text("この日の中華の献立はありません")
    end
  end

  it "日付を切り替えると、献立がない日はそのことを出す" do
    menu("鮭弁当")
    visit menus_path

    click_link "1/6（水）"

    expect(page).to have_text("この日の献立はまだありません")
  end

  it "残数が1なら「注文する」を出す" do
    menu("鮭弁当", max_quantity: 1)

    visit menus_path

    expect(page).to have_css("main li a", exact_text: "注文する")
  end

  it "残数があっても、締切を過ぎたら「注文する」を出さない" do
    menu("鮭弁当")
    travel_to Time.zone.local(2027, 1, 5, 11, 0)

    visit menus_path(date: "2027-01-05")

    expect(page).to have_css("main li", text: "締切を過ぎました").and have_no_link("注文する")
  end

  it "/ を開くと、未ログインは献立一覧へ移る" do
    visit root_path

    expect(page).to have_current_path(menus_path)
  end

  describe "注文できない献立" do
    before { menu("鮭弁当", max_quantity: 0) }

    it "売り切れと出す" do
      visit menus_path

      expect(page).to have_css("main li", text: "売り切れ")
      expect(page).to have_no_link("注文する")
    end

    it "締切も過ぎていれば、締切を出す" do
      travel_to Time.zone.local(2027, 1, 5, 11, 0)
      visit menus_path(date: "2027-01-05")

      expect(page).to have_css("main li", text: "締切を過ぎました")
      expect(page).to have_no_css("main li", text: "売り切れ")
    end
  end
end
