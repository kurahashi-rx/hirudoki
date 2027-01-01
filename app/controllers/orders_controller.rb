# 利用者の手動の注文と、注文の詳細
class OrdersController < ApplicationController
  before_action :require_user
  before_action :set_daily_menu, only: %i[new create]
  before_action :reject_file_in_address, only: :create

  def new
    @order = Order.new(user: current_user, daily_menu: @daily_menu, quantity: 1, **last_destination)
    # 1個も注文できないときは、理由をエラーに入れて、入力欄の代わりに出す
    @order.check_orderable
  end

  def create
    @order = Order.new(order_params.merge(user: current_user, daily_menu: @daily_menu))

    if @order.place
      redirect_to mypage_path, notice: t(".success")
    else
      # Turbo はステータスが 422 のときに、フォームの再表示を画面に反映する
      render :new, status: :unprocessable_entity
    end
  end

  def show
    # ほかの利用者の注文は、存在しない注文と同じ 404 にする
    @order = current_user.orders.find(params[:id])
  end

  private
    def order_params
      params.expect(order: %i[quantity delivery_area_id delivery_address seen_bento_id])
    end

    # 住所にファイルを送られると、オブジェクトを文字にしたものが保存されるので弾く
    def reject_file_in_address
      head :unprocessable_entity if order_params[:delivery_address].is_a?(ActionDispatch::Http::UploadedFile)
    end

    # 画面を開くときはクエリ、送信するときはフォームの値で受け取る。なければ 404
    def set_daily_menu
      # 送信のまとまりの形がおかしいとき（改ざん）は、expect が 400 にする
      id = action_name == "new" ? params[:daily_menu_id] : params.expect(order: [ :daily_menu_id ])[:daily_menu_id]
      @daily_menu = DailyMenu.find(id.to_s)
    end

    # 配達先の初期値は、直近の注文の値。無効になったエリアは選ばない
    def last_destination
      last = current_user.orders.order(created_at: :desc, id: :desc).first
      return {} unless last

      { delivery_area: (last.delivery_area if last.delivery_area.active?), delivery_address: last.delivery_address }
    end
end
