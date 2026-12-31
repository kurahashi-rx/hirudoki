class MypageController < ApplicationController
  before_action :require_user

  def show
    @orders = current_user.orders.recent_first.includes(daily_menu: :bento)
  end
end
