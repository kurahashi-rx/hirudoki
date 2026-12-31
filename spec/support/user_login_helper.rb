# スペックで利用者を「ログイン済み」にする。読み込みは rails_helper.rb の config.include
module UserRequestLoginHelper
  def sign_in_as_user(user)
    post login_path, params: { email: user.email, password: user.password }
  end
end

module UserSystemLoginHelper
  def sign_in_as_user(user)
    visit login_path
    fill_in "メールアドレス", with: user.email
    fill_in "パスワード", with: user.password
    click_button "ログインする"
    # ログインが終わる前に次の画面を開かないように待つ
    find("[role=status]", text: "ログインしました")
  end
end
