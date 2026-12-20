# 管理画面の入口。ログインが必要な管理画面のコントローラーは、すべてこれを継承する
class Admin::BaseController < ApplicationController
  layout "admin"

  before_action :require_admin

  helper_method :current_admin

  private
    def current_admin
      @current_admin ||= Admin.find_by(id: session[:admin_id])
    end

    def require_admin
      redirect_to admin_login_path, alert: t("admin.base.require_admin") unless current_admin
    end
end
