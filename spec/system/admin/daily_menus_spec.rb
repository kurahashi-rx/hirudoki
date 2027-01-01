require "rails_helper"

RSpec.describe "管理者の日別献立", :aggregate_failures, type: :system do
  let(:admin) { create(:admin) }
  let(:types) { %w[japanese western chinese healthy] }
  let(:bentos) { types.index_with { |type| create(:bento, name: "#{type}の弁当", bento_type: type) } }

  # 水曜。翌月は年をまたいで 2027年1月になる
  before do
    travel_to Time.zone.local(2026, 12, 30, 12, 0)
    sign_in_as_admin(admin)
  end

  def register(date, only: types, max_quantity: 30)
    travel_to(date.in_time_zone) do
      only.each { |type| create(:daily_menu, served_on: date, bento: bentos[type], max_quantity: max_quantity) }
    end
    travel_to Time.zone.local(2026, 12, 30, 12, 0)
  end

  # カレンダーの日付のリンク
  def day(label)
    find("#calendar a[aria-label^='#{label}（']")
  end

  describe "月の切り替え" do
    def have_current_month(label)
      have_css("a[aria-current=page]", text: label)
    end

    it "最初は今月を出す" do
      visit admin_daily_menus_path

      expect(page).to have_current_month("今月（12月）")
      expect(page).to have_css("#calendar a[aria-label^='12月31日（']")
    end

    it "「翌月」と「今月」で切り替わる" do
      visit admin_daily_menus_path

      click_link "翌月（1月）"
      expect(page).to have_current_month("翌月（1月）").and have_css("#calendar a[aria-label^='1月31日（']")

      click_link "今月（12月）"
      expect(page).to have_current_month("今月（12月）").and have_css("#calendar a[aria-label^='12月31日（']")
    end

    it "先月と翌々月へ移るリンクはない" do
      visit admin_daily_menus_path(month: "next")

      expect(page).to have_no_link(href: /2026-11|2027-02/)
      expect(page).to have_no_text(/先月|翌々月/)
    end
  end

  describe "確認が必要な日" do
    # 今日は和食の弁当が非販売でヘルシーが未登録、明日は非販売だけ
    before do
      register(Date.new(2026, 12, 30), only: types.first(3))
      register(Date.new(2026, 12, 31))
    end

    it "日数と、マスの「未登録」「非販売」を出し、過ぎた日のマスには出さない" do
      bentos["japanese"].update!(on_sale: false)
      visit admin_daily_menus_path

      expect(page).to have_text("確認が必要な日：2日")
      expect(day("12月30日")).to have_text("未登録").and have_text("非販売")
      expect(day("12月31日")).to have_text("非販売").and have_no_text("未登録")
    end

    it "過ぎた日のマスには印を出さない" do
      visit admin_daily_menus_path

      expect(day("12月29日")).to have_no_text("未登録")
    end

    it "0日なら「確認が必要な日はありません」と出す" do
      travel_to(Time.zone.local(2026, 12, 30, 12, 0)) { create(:daily_menu, bento: bentos["healthy"]) }
      visit admin_daily_menus_path

      expect(page).to have_text("確認が必要な日はありません")
    end
  end

  describe "選んだ日の献立" do
    def day_rows
      within("#day_menus") { all("li").map { |item| item.text.squish } }
    end

    before do
      register(Date.new(2026, 12, 29), only: %w[chinese])
      register(Date.new(2026, 12, 30), only: %w[healthy], max_quantity: 5)
      register(Date.new(2026, 12, 31), only: %w[western japanese], max_quantity: 12)
      bentos["western"].update!(on_sale: false)
      visit admin_daily_menus_path
    end

    it "日付を押すと、その日の弁当名と上限を出し、未登録と非販売が分かる。ほかの日の献立は出さない" do
      day("12月31日").click

      expect(page).to have_css("#day_menus h2", text: "12月31日（木）")
      expect(day_rows)
        .to eq([ "和食 japaneseの弁当 上限 12 変更する", "洋食 westernの弁当 非販売 上限 12 変更する", "中華 未登録 登録する", "ヘルシー 未登録 登録する" ])
    end

    it "選んだ日だけに aria-current が付く" do
      day("12月31日").click

      expect(page).to have_css("#calendar a[aria-current=true][aria-label^='12月31日']")
      expect(page).to have_css("#calendar a[aria-current]", count: 1)
    end

    it "過ぎた日も押せる" do
      day("12月29日").click

      expect(page).to have_css("#day_menus li", text: "chineseの弁当")
    end
  end

  describe "「登録する」" do
    def register_link(type_name)
      within("#day_menus") { find("li", text: type_name).find_link("登録する") }
    end

    it "今日の未登録のタイプから、その提供日とタイプの登録画面を開ける" do
      visit admin_daily_menus_path

      register_link("洋食").click

      expect(page).to have_css("dl", text: "2026年12月30日（水）").and have_css("dl", text: "洋食")
    end

    it "翌月末にも出て、その提供日とタイプの登録画面を開ける" do
      visit admin_daily_menus_path(date: "2027-01-31")
      expect(page).to have_css("#day_menus a", text: "登録する", count: 4)

      register_link("中華").click

      expect(page).to have_css("dl", text: "2027年1月31日（日）").and have_css("dl", text: "中華")
    end

    it "過ぎた日には出ない" do
      visit admin_daily_menus_path(date: "2026-12-29")

      expect(page).to have_css("#day_menus li", count: 4)
      expect(page).to have_no_link("登録する")
    end

    it "登録済みのタイプには、弁当が非販売でも出ない" do
      register(Date.new(2026, 12, 30), only: %w[japanese western])
      bentos["western"].update!(on_sale: false)

      visit admin_daily_menus_path

      expect(page).to have_css("#day_menus a", text: "登録する", count: 2)
    end
  end

  describe "登録" do
    before do
      create(:bento, name: "エビフライ弁当", bento_type: "western", position: 20)
      create(:bento, name: "ハンバーグ弁当", bento_type: "western", position: 10)
      create(:bento, :off_sale, name: "休止の弁当", bento_type: "western", position: 1)
      create(:bento, name: "和食の弁当", position: 2)
    end

    def open_form
      visit new_admin_daily_menu_path(date: "2027-01-09", bento_type: "western")
    end

    it "提供日とタイプを表示し、弁当は未選択、上限は空で開く" do
      open_form

      expect(page).to have_css("dl", text: "2027年1月9日（土）").and have_css("dl", text: "洋食")
      expect(page).to have_select("弁当", selected: "選択してください")
      expect(page).to have_field("提供数上限", with: "")
    end

    it "選択肢は、そのタイプの販売中の弁当だけを表示順に並べる" do
      open_form

      expect(page).to have_select("弁当", options: %w[選択してください ハンバーグ弁当 エビフライ弁当])
    end

    it "販売中の弁当がないタイプは、その旨を出す" do
      visit new_admin_daily_menu_path(date: "2027-01-09", bento_type: "healthy")

      expect(page).to have_text("販売中の弁当がありません")
    end

    def submit_form(max_quantity:, bento: nil)
      select bento, from: "弁当" if bento
      fill_in "提供数上限", with: max_quantity
      click_button "登録する"
    end

    def open_form_from_list
      visit admin_daily_menus_path(date: "2027-01-09")
      within("#day_menus") { find("li", text: "洋食").click_link("登録する") }
    end

    it "一覧の「登録する」から登録すると、その提供日を選んだ一覧へ移る" do
      open_form_from_list
      submit_form(bento: "ハンバーグ弁当", max_quantity: "25")

      expect(page).to have_css("[role=status]", text: "献立を登録しました")
      expect(page).to have_css("#day_menus h2", text: "1月9日（土）")
      expect(page).to have_css("#day_menus li", text: "ハンバーグ弁当")
    end

    it "誤りがあれば、件数と各欄のエラーを出し、入力した値が残る" do
      open_form
      submit_form(max_quantity: "1001")

      expect(page).to have_text("2件の入力に誤りがあります")
      expect(page).to have_text("弁当を入力してください").and have_text("提供数上限は1000以下の値にしてください")
      expect(page).to have_field("提供数上限", with: "1001")
    end

    it "「キャンセル」で、その提供日を選んだ一覧へ戻る" do
      open_form
      click_link "キャンセル"

      expect(page).to have_css("#day_menus h2", text: "1月9日（土）")
    end
  end

  describe "変更" do
    let(:bento) { create(:bento, name: "酢豚弁当", bento_type: "chinese", position: 3) }
    let!(:daily_menu) { create(:daily_menu, served_on: "2027-01-20", bento: bento, max_quantity: 20) }

    before do
      create(:bento, name: "油淋鶏弁当", bento_type: "chinese", position: 2)
      create(:bento, name: "麻婆豆腐弁当", bento_type: "chinese", position: 1)
      create(:bento, :off_sale, name: "休止の弁当", bento_type: "chinese")
      create(:bento, name: "和食の弁当")
    end

    def open_form_from_list(date: "2027-01-20")
      visit admin_daily_menus_path(date: date)
      within("#day_menus") { find("li", text: "中華").click_link("変更する") }
    end

    it "一覧の「変更する」から、今の値が入った画面が開く" do
      open_form_from_list

      expect(page).to have_css("dl", text: "2027年1月20日（水）").and have_css("dl", text: "中華")
      expect(page).to have_select("弁当", selected: "酢豚弁当", options: %w[麻婆豆腐弁当 油淋鶏弁当 酢豚弁当])
      expect(page).to have_field("提供数上限", with: "20")
    end

    it "過ぎた日の献立にも「変更する」が出る" do
      past = create(:daily_menu, bento: bento)
      travel_to Time.zone.local(2026, 12, 31, 12, 0)

      open_form_from_list(date: past.served_on)

      expect(page).to have_css("dl", text: "2026年12月30日（水）")
    end

    it "今の弁当が非販売なら、選択肢に「（非販売）」を付けて出す" do
      bento.update!(on_sale: false)
      open_form_from_list

      expect(page).to have_select("弁当", selected: "酢豚弁当（非販売）", options: %w[酢豚弁当（非販売） 麻婆豆腐弁当 油淋鶏弁当])
    end

    it "別の弁当に差し替えると、その提供日を選んだ一覧へ移る" do
      open_form_from_list
      select "油淋鶏弁当", from: "弁当"
      click_button "更新する"

      expect(page).to have_css("[role=status]", text: "献立を更新しました")
      expect(page).to have_css("#day_menus h2", text: "1月20日（水）").and have_css("#day_menus li", text: "油淋鶏弁当")
    end

    it "注文があれば、弁当は表示だけにして理由を出す" do
      create(:order, daily_menu: daily_menu)
      open_form_from_list

      expect(page).to have_text("酢豚弁当").and have_text("注文があるので変えられない")
      expect(page).to have_no_select("弁当")
    end

    it "「キャンセル」で、その提供日を選んだ一覧へ戻る" do
      open_form_from_list
      click_link "キャンセル"

      expect(page).to have_css("#day_menus h2", text: "1月20日（水）")
    end
  end

  describe "削除" do
    let!(:daily_menu) { create(:daily_menu, served_on: "2027-01-20", bento: bentos["chinese"]) }

    it "確認してから削除し、その提供日を選んだ一覧へ移る" do
      visit edit_admin_daily_menu_path(daily_menu)

      accept_confirm("1月20日（水）の「chineseの弁当」の献立を削除しますか？") { click_button "この献立を削除する" }

      expect(page).to have_css("[role=status]", text: "献立を削除しました")
      expect(page).to have_css("#day_menus h2", text: "1月20日（水）").and have_no_css("#day_menus", text: "chineseの弁当")
    end

    it "注文があれば、ボタンを押せない見た目にして理由を結び付ける" do
      create(:order, daily_menu: daily_menu)
      visit edit_admin_daily_menu_path(daily_menu)

      button = find_button("この献立を削除する", disabled: true)
      expect(page).to have_css("##{button["aria-describedby"]}", text: "注文があるため削除できません")
    end
  end
end
