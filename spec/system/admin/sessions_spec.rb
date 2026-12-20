require "rails_helper"

RSpec.describe "管理者のログイン・ログアウト", :aggregate_failures, type: :system do
  let(:admin) { create(:admin) }

  def log_in(password: admin.password)
    visit admin_login_path
    fill_in "メールアドレス", with: admin.email
    fill_in "パスワード", with: password
    click_button "ログインする"
  end

  it "ログインすると弁当一覧に移り、ログアウトボタンが出る" do
    log_in

    expect(page).to have_text("ログインしました")
    expect(page).to have_current_path(admin_bentos_path)
    expect(page).to have_button("ログアウト")
  end

  it "失敗するとメールアドレスが残り、文言が出る" do
    log_in(password: "wrong-password")

    expect(page).to have_text("メールアドレスまたはパスワードが違います")
    expect(page).to have_field("メールアドレス", with: admin.email)
    expect(page).to have_field("パスワード", with: "")
  end

  it "ログアウトするとログイン画面に移る" do
    sign_in_as_admin(admin)

    click_button "ログアウト"

    expect(page).to have_text("ログアウトしました")
    expect(page).to have_current_path(admin_login_path)
  end
end
