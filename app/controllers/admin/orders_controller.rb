class Admin::OrdersController < Admin::BaseController
  def index
    @orders = Order.recent_first.includes(:user, daily_menu: :bento)
  end
end
