# 利用者のログイン状態。ApplicationController が取り込み、ログインが必要な画面は before_action :require_user を書く
module UserAuthentication
  extend ActiveSupport::Concern

  # 開こうとした画面の URL はセッション（Cookie は 4KB まで）に控えるので、長すぎるものは控えない
  MAX_RETURN_TO_BYTESIZE = 1024

  included do
    helper_method :current_user
  end

  private
    # 管理者のログイン（session[:admin_id]）では利用者にならない。レコードが消えていたら未ログインとして扱う
    def current_user
      @current_user ||= User.find_by(id: session[:user_id])
    end

    def require_user
      return if current_user

      remember_return_to
      redirect_to login_path, alert: t("user_authentication.require_user")
    end

    # ログインと利用者登録の画面は、ログイン済みなら使わせない
    def redirect_signed_in_user
      redirect_to mypage_path if current_user
    end

    # セッションを作り直してログインし（ADR-0003）、移り先を返す
    def sign_in_user(user)
      return_to = session[:return_to]
      reset_session
      session[:user_id] = user.id
      return_to || mypage_path
    end

    def remember_return_to
      # HEAD は GET と同じ扱いで届く
      return unless request.get? || request.head?

      path = request.fullpath
      session[:return_to] = path if path.bytesize <= MAX_RETURN_TO_BYTESIZE
    end
end
