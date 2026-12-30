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
        .to eq([ "和食 japaneseの弁当 上限 12", "洋食 westernの弁当 非販売 上限 12", "中華 未登録", "ヘルシー 未登録" ])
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
end
