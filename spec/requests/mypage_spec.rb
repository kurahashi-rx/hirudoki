require "rails_helper"

RSpec.describe "マイページ", :aggregate_failures, type: :request do
  def expect_login_required
    expect(response).to redirect_to(login_path)
    follow_redirect!
    expect(response.body).to include("ログインしてください")
  end

  it "ログインしていなければ、ログイン画面へ移る" do
    get mypage_path

    expect_login_required
  end

  it "管理者のログインでは使えない" do
    sign_in_as_admin(create(:admin))

    get mypage_path

    expect_login_required
  end

  it "ログイン中に利用者のレコードが消えたら、未ログインとして扱う" do
    user = create(:user)
    sign_in_as_user(user)
    user.destroy!

    get mypage_path

    expect_login_required
  end
end
