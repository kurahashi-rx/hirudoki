class Admin::DailyMenusController < Admin::BaseController
  def index
    # date があれば month は見ない
    @calendar = DailyMenuCalendar.new(date: selected_date, next_month: params[:month] == "next")
  end

  private
    # 指定がなければ nil。日付でない値（配列などへの改ざんも含む）は今日にする
    def selected_date
      return unless params.key?(:date)

      # 配列などは文字列にすると日付として読めることがあるので、文字列だけを変換する
      value = params[:date]
      (ActiveModel::Type::Date.new.cast(value) if value.is_a?(String)) || Date.current
    end
end
