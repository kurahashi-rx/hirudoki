require "rails_helper"

RSpec.describe "利用者のログイン・ログアウト", :aggregate_failures, type: :request do
  let(:user) { create(:user) }

  def log_in(email: user.email, password: user.password)
    post login_path, params: { email: email, password: password }
  end

  describe "POST /login" do
    # ブラウザの email の欄は前後の空白を除いて送るので、サーバー側はここで確かめる
    it "メールアドレスに大文字や前後の空白があってもログインできる" do
      log_in(email: "  #{user.email.upcase} ")

      expect(response).to redirect_to(mypage_path)
      expect(session[:user_id]).to eq(user.id)
    end

    it "ログインを求められて来たときは、開こうとした画面へ移る" do
      get mypage_path(from: "mail")

      log_in

      expect(response).to redirect_to(mypage_path(from: "mail"))
    end

    it "開こうとした画面は1回だけ使う" do
      get mypage_path(from: "mail")
      log_in
      delete logout_path

      log_in

      expect(response).to redirect_to(mypage_path)
    end

    it "開こうとした画面の URL が長すぎるときは控えず、マイページへ移る" do
      get mypage_path(q: "a" * 5000)
      expect(response).to redirect_to(login_path)

      log_in

      expect(response).to redirect_to(mypage_path)
    end

    it "パスワードが違うと 422 で共通の文言を出し、メールアドレスだけを残す" do
      log_in(password: "wrong-password")

      expect(response).to have_http_status(422)
      expect(response.body).to include("メールアドレスまたはパスワードが違います", user.email)
      expect(response.body).not_to include("wrong-password")
      expect(session[:user_id]).to be_nil
    end

    it "登録されていないメールアドレスでも 422 で同じ文言を出す" do
      log_in(email: "nobody@example.com", password: "password123")

      expect(response).to have_http_status(422)
      expect(response.body).to include("メールアドレスまたはパスワードが違います")
    end

    it "ログインの前後でセッションIDが変わる" do
      get mypage_path
      before_id = session.id.to_s

      log_in

      expect(before_id).to be_present
      expect(session.id.to_s).not_to eq(before_id)
    end

    it "同じブラウザの管理者のログインは切れる" do
      sign_in_as_admin(create(:admin))

      log_in
      get admin_bentos_path

      expect(response).to redirect_to(admin_login_path)
    end

    it "管理者のログインをすると、利用者のログインは切れる" do
      log_in

      sign_in_as_admin(create(:admin))
      get mypage_path

      expect(response).to redirect_to(login_path)
    end

    it "管理者のログアウトをすると、利用者のログインは切れる" do
      log_in

      delete admin_logout_path
      get mypage_path

      expect(response).to redirect_to(login_path)
    end
  end

  describe "回数制限" do
    # rate_limit はキャッシュストアを読み込み時に固定し、テストでは何も数えない null_store になる。
    # この中だけ increment をメモリのストアに任せる（allow は example が終わると元に戻る）
    before do
      memory = ActiveSupport::Cache::MemoryStore.new
      allow(SessionsController.cache_store).to receive(:increment) do |*args, **options|
        memory.increment(*args, **options)
      end
      9.times { log_in(password: "wrong-password") }
    end

    it "3分以内の10回目は通常どおり処理し、11回目は 429 で弾く" do
      log_in(password: "wrong-password")
      expect(response).to have_http_status(422)
      log_in
      expect(response).to have_http_status(:too_many_requests)
      expect(response.body).to include("しばらくしてからもう一度お試しください")
    end

    it "管理者のログインとは別に数える" do
      2.times { log_in(password: "wrong-password") }

      sign_in_as_admin(create(:admin))

      expect(response).to redirect_to(admin_bentos_path)
    end
  end

  describe "ログイン済み" do
    before { sign_in_as_user(user) }

    it "ログイン画面を開くとマイページへ移る" do
      get login_path

      expect(response).to redirect_to(mypage_path)
    end

    it "ログインを送信しても何もせず、マイページへ移る" do
      other = create(:user)

      log_in(email: other.email, password: other.password)

      expect(response).to redirect_to(mypage_path)
      expect(session[:user_id]).to eq(user.id)
    end
  end

  describe "DELETE /logout" do
    it "セッションを作り直す" do
      sign_in_as_user(user)
      before_id = session.id.to_s

      delete logout_path

      expect(response).to redirect_to(login_path)
      expect([ session.id.to_s == before_id, session[:user_id] ]).to eq([ false, nil ])
    end

    it "同じブラウザの管理者のログインも切れる" do
      sign_in_as_admin(create(:admin))

      delete logout_path
      get admin_bentos_path

      expect(response).to redirect_to(admin_login_path)
    end
  end
end
