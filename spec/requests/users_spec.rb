require "rails_helper"

RSpec.describe "利用者登録", :aggregate_failures, type: :request do
  let(:valid_params) do
    { name: "山田太郎", email: "taro@example.com", phone_number: "090-1234-5678",
      password: "password123", password_confirmation: "password123" }
  end

  def sign_up(**changes)
    post signup_path, params: { user: valid_params.merge(changes) }
  end

  describe "POST /signup" do
    it "登録するとログインした状態になり、マイページへ移る" do
      expect { sign_up }.to change(User, :count).by(1)

      expect(response).to redirect_to(mypage_path)
      expect(session[:user_id]).to eq(User.last.id)
      follow_redirect!
      expect(response.body).to include("利用者登録しました")
    end

    it "ログインを求められて来たときは、開こうとした画面へ移る" do
      get mypage_path(from: "mail")

      sign_up

      expect(response).to redirect_to(mypage_path(from: "mail"))
    end

    it "登録の前後でセッションIDが変わる" do
      get mypage_path
      before_id = session.id.to_s

      sign_up

      expect(before_id).to be_present
      expect(session.id.to_s).not_to eq(before_id)
    end

    it "同じブラウザの管理者のログインは切れる" do
      sign_in_as_admin(create(:admin))

      sign_up
      get admin_bentos_path

      expect(response).to redirect_to(admin_login_path)
    end

    it "入力に誤りがあると 422 で、登録もログインもしない" do
      expect { sign_up(email: "taro") }.not_to change(User, :count)

      expect(response).to have_http_status(422)
      expect(session[:user_id]).to be_nil
    end

    # 画面のフォームは文字列しか送らないが、JSON では数値や真偽値を送れる（common C2）
    [ 12_345_678, true, 1.5 ].each do |value|
      it "パスワードに #{value.inspect} を送られても 500 にしない" do
        body = { user: valid_params.merge(password: value, password_confirmation: value) }

        post signup_path, params: body.to_json, headers: { "CONTENT_TYPE" => "application/json" }

        expect(response).not_to have_http_status(:internal_server_error)
      end
    end
  end

  describe "ログイン済み" do
    let!(:user) { create(:user) }

    before { sign_in_as_user(user) }

    it "利用者登録の画面を開くとマイページへ移る" do
      get signup_path

      expect(response).to redirect_to(mypage_path)
    end

    it "登録を送信しても何もせず、マイページへ移る" do
      expect { sign_up }.not_to change(User, :count)

      expect(response).to redirect_to(mypage_path)
      expect(session[:user_id]).to eq(user.id)
    end
  end
end
