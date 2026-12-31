require "rails_helper"

RSpec.describe "利用者の画面の共通ヘッダー", :aggregate_failures, type: :system do
  def open_menu
    find("summary[aria-label=メニュー]").click
  end

  def menu_links
    all("header nav a").map(&:text)
  end

  describe "未ログイン" do
    it "献立一覧に、見出しと「ログイン」を出す" do
      visit menus_path

      expect(page).to have_css("header h1", text: "献立一覧")
      expect(page).to have_css("header a", exact_text: "ログイン")
      expect(page).to have_no_button("ログアウト")
    end

    it "メニューには献立、ログイン、利用者登録を載せ、今いる画面に印を付ける" do
      visit login_path
      open_menu

      expect(menu_links).to eq([ "献立", "ログイン", "利用者登録" ])
      expect(page).to have_css("header nav a[aria-current='page']", exact_text: "ログイン")
    end

    it "右上の「ログイン」でログイン画面へ移る" do
      visit menus_path

      within("header") { click_link "ログイン" }

      expect(page).to have_current_path(login_path)
      expect(page).to have_css("header h1", text: "ログイン")
    end
  end

  describe "ログイン中" do
    before { sign_in_as_user(create(:user)) }

    it "見出しと「ログアウト」を出し、「ログイン」は出さない" do
      expect(page).to have_css("header h1", text: "マイページ")
      expect(page).to have_css("header button", exact_text: "ログアウト")
      expect(page).to have_no_css("header a", exact_text: "ログイン")
    end

    it "メニューにはマイページと献立を載せる" do
      visit menus_path
      open_menu

      expect(menu_links).to eq([ "マイページ", "献立" ])
      click_link "マイページ"
      expect(page).to have_current_path(mypage_path)
    end
  end

  it "管理者のログイン画面には出さない" do
    visit admin_login_path

    expect(page).to have_button("ログインする")
    expect(page).to have_no_css("header")
    expect(page).to have_no_css("summary")
  end
end
