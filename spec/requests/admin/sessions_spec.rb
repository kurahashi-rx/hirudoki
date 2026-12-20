require "rails_helper"

RSpec.describe "管理者のログイン・ログアウト", :aggregate_failures, type: :request do
  let(:admin) { create(:admin) }

  def log_in(email: admin.email, password: admin.password)
    post admin_login_path, params: { email: email, password: password }
  end

  describe "POST /admin/login" do
    it "正しいメールアドレスとパスワードなら弁当一覧へ移る" do
      log_in

      expect(response).to redirect_to(admin_bentos_path)
      follow_redirect!
      expect(response.body).to include("ログインしました")
    end

    it "ログインの前後でセッションIDが変わる" do
      get admin_bentos_path
      before_id = session.id.to_s

      log_in

      expect(before_id).to be_present
      expect(session.id.to_s).not_to eq(before_id)
    end

    it "パスワードが違うと 422 で共通の文言を出し、メールアドレスだけを残す" do
      log_in(password: "wrong-password")

      expect(response).to have_http_status(422)
      expect(response.body).to include("メールアドレスまたはパスワードが違います", admin.email)
      expect(response.body).not_to include("wrong-password")
    end

    it "登録されていないメールアドレスでも 422 で同じ文言を出す" do
      log_in(email: "nobody@example.com", password: "password123")

      expect(response).to have_http_status(422)
      expect(response.body).to include("メールアドレスまたはパスワードが違います")
    end
  end

  describe "回数制限" do
    # rate_limit はキャッシュストアを読み込み時に固定し、テストでは何も数えない null_store になる。
    # この中だけ increment をメモリのストアに任せる（allow は example が終わると元に戻る）
    before do
      memory = ActiveSupport::Cache::MemoryStore.new
      allow(Admin::SessionsController.cache_store).to receive(:increment) do |*args, **options|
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
  end

  describe "GET /admin/login" do
    it "ログイン済みなら弁当一覧へ移る" do
      sign_in_as_admin(admin)

      get admin_login_path

      expect(response).to redirect_to(admin_bentos_path)
    end
  end

  describe "DELETE /admin/logout" do
    before do
      sign_in_as_admin(admin)
      delete admin_logout_path
    end

    it "ログイン画面へ移り、文言を出す" do
      expect(response).to redirect_to(admin_login_path)
      follow_redirect!
      expect(response.body).to include("ログアウトしました")
    end

    it "弁当一覧は開けなくなる" do
      get admin_bentos_path

      expect(response).to redirect_to(admin_login_path)
    end
  end

  describe "ログイン中に管理者のレコードが消えたとき" do
    before do
      sign_in_as_admin(admin)
      admin.destroy!
    end

    it "未ログインとして扱い、ログイン画面へ移る" do
      get admin_bentos_path

      expect(response).to redirect_to(admin_login_path)
      follow_redirect!
      expect(response.body).to include("ログインしてください")
    end
  end
end
