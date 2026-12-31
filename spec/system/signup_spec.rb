require "rails_helper"

RSpec.describe "利用者登録", :aggregate_failures, type: :system do
  def sign_up(email: "taro@example.com")
    visit signup_path
    fill_in "氏名", with: "山田太郎"
    fill_in "メールアドレス", with: email
    fill_in "電話番号", with: "090-1234-5678"
    fill_in "パスワード", with: "password123"
    fill_in "パスワード（確認）", with: "password123"
    click_button "登録する"
  end

  it "登録するとマイページへ移る" do
    sign_up

    expect(page).to have_text("利用者登録しました")
    expect(page).to have_current_path(mypage_path)
    expect(page).to have_button("ログアウト")
  end

  describe "入力に誤りがあるとき" do
    before { sign_up(email: "taro") }

    it "直す所を日本語で出す" do
      expect(page).to have_text("1件の入力に誤りがあります")
      expect(page).to have_text("メールアドレスは不正な値です")
    end

    it "入力した値を残し、パスワードの2欄は空にする" do
      expect(page).to have_field("氏名", with: "山田太郎")
      expect(page).to have_field("メールアドレス", with: "taro")
      expect(page).to have_field("電話番号", with: "090-1234-5678")
      expect(page).to have_field("パスワード", with: "")
      expect(page).to have_field("パスワード（確認）", with: "")
    end
  end

  it "ログイン画面と行き来できる" do
    visit login_path
    within("main") { click_link "利用者登録" }
    expect(page).to have_css("header h1", text: "利用者登録")

    within("main") { click_link "ログイン" }
    expect(page).to have_current_path(login_path)
  end
end
