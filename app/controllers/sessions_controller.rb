class SessionsController < ApplicationController
  include LoginRateLimit

  before_action :redirect_signed_in_user, only: %i[new create]

  def new
  end

  def create
    user = User.authenticate_by(email: params[:email].to_s, password: params[:password].to_s)

    if user
      redirect_to sign_in_user(user), notice: t(".success")
    else
      flash.now[:alert] = t(".failure")
      render :new, status: :unprocessable_entity
    end
  end

  def destroy
    reset_session
    redirect_to login_path, notice: t(".success")
  end
end
