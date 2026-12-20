# ログイン画面は守らないので、Admin::BaseController ではなく ApplicationController を継承する
class Admin::SessionsController < ApplicationController
  rate_limit to: 10, within: 3.minutes, only: :create, with: :reject_too_many_attempts

  def new
    redirect_to admin_bentos_path if Admin.exists?(id: session[:admin_id])
  end

  def create
    admin = Admin.authenticate_by(email: params[:email].to_s, password: params[:password].to_s)

    if admin
      reset_session
      session[:admin_id] = admin.id
      redirect_to admin_bentos_path, notice: t(".success")
    else
      flash.now[:alert] = t(".failure")
      render :new, status: :unprocessable_entity
    end
  end

  def destroy
    reset_session
    redirect_to admin_login_path, notice: t(".success")
  end

  private
    def reject_too_many_attempts
      flash.now[:alert] = t("admin.sessions.create.too_many_attempts")
      render :new, status: :too_many_requests
    end
end
