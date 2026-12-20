# スペックで管理者を「ログイン済み」にする。読み込みは rails_helper.rb の config.include
module AdminRequestLoginHelper
  def sign_in_as_admin(admin)
    post admin_login_path, params: { email: admin.email, password: admin.password }
  end
end

module AdminSystemLoginHelper
  def sign_in_as_admin(admin)
    visit admin_login_path
    fill_in "メールアドレス", with: admin.email
    fill_in "パスワード", with: admin.password
    click_button "ログインする"
    # ログインが終わる前に次の画面を開かないように待つ
    find("[role=status]", text: "ログインしました")
  end
end
