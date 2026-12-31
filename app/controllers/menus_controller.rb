# 利用者の献立一覧。ログインしていなくても見られる
class MenusController < ApplicationController
  def index
    @dates = DailyMenu.orderable_dates.to_a
    @date = selected_date
    @bento_type = params[:type] if Bento.bento_types.keys.include?(params[:type])
    @daily_menus = daily_menus
    # 残数は、献立ごとに問い合わせず、まとめて数える
    @ordered_quantities = Order.not_canceled.where(daily_menu: @daily_menus).group(:daily_menu_id).sum(:quantity)
  end

  private
    # 指定がないときと、選べる日でないときは、締切までは今日、過ぎたら明日にする
    def selected_date
      # 配列などは文字列にすると日付として読めることがあるので、文字列だけを変換する
      date = ActiveModel::Type::Date.new.cast(params[:date]) if params[:date].is_a?(String)
      return date if @dates.include?(date)

      today = Date.current
      Time.current > DailyMenu.deadline_on(today) ? today.next_day : today
    end

    # 販売中の弁当の献立を、弁当タイプの順に返す
    def daily_menus
      menus = DailyMenu.where(served_on: @date).joins(:bento).merge(Bento.on_sale).includes(bento: { image_attachment: :blob })
      menus = menus.of_type(@bento_type) if @bento_type
      menus.sort_by { |menu| Bento.bento_types.keys.index(menu.bento.bento_type) }
    end
end
