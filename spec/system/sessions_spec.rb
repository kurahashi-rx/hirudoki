require "rails_helper"

RSpec.describe "利用者のログイン・ログアウト", :aggregate_failures, type: :system do
  let!(:user) { create(:user, name: "山田太郎", email: "taro@example.com") }

  def log_in(email: user.email)
    fill_in "メールアドレス", with: email
    fill_in "パスワード", with: user.password
    click_button "ログインする"
  end

  it "大文字や前後の空白があってもログインでき、マイページへ移る" do
    visit login_path

    log_in(email: "  Taro@Example.COM ")

    expect(page).to have_text("ログインしました")
    expect(page).to have_current_path(mypage_path)
    expect(page).to have_button("ログアウト")
  end

  it "ログインを求められて来たときは、開こうとした画面へ移る" do
    visit mypage_path(from: "mail")
    expect(page).to have_text("ログインしてください")

    log_in

    expect(page).to have_current_path(mypage_path(from: "mail"))
  end

  describe "ログアウト" do
    before do
      sign_in_as_user(user)
      click_button "ログアウト"
    end

    it "ログイン画面に移り、文言が出る" do
      expect(page).to have_text("ログアウトしました")
      expect(page).to have_current_path(login_path)
    end

    it "マイページは開けなくなる" do
      expect(page).to have_text("ログアウトしました")

      visit mypage_path

      expect(page).to have_text("ログインしてください")
    end
  end
end
