class UsersController < ApplicationController
  before_action :redirect_signed_in_user

  def new
    @user = User.new
  end

  def create
    @user = User.new(user_params)

    if @user.save
      redirect_to sign_in_user(@user), notice: t(".success")
    else
      # Turbo はステータスが 422 のときに、フォームの再表示を画面に反映する
      render :new, status: :unprocessable_entity
    end
  end

  private
    def user_params
      params.expect(user: %i[name email phone_number password password_confirmation])
    end
end
