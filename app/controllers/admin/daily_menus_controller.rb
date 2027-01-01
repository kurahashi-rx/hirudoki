class Admin::DailyMenusController < Admin::BaseController
  # タイプは献立の列ではないので、献立の項目とは別に受け取る
  before_action :set_bento_type, only: %i[new create]
  before_action :set_daily_menu, only: %i[edit update destroy]

  def index
    # date があれば month は見ない
    @calendar = DailyMenuCalendar.new(date: selected_date, next_month: params[:month] == "next")
  end

  def new
    date = cast_date(params[:date])
    # 画面を開けるかどうかは入力のエラーではないので、モデルの検証にはしない
    return reject_unregistrable(params[:date]) unless registrable?(date)

    @daily_menu = DailyMenu.new(served_on: date)
  end

  def create
    @daily_menu = DailyMenu.new(daily_menu_params)

    if @daily_menu.save
      redirect_to admin_daily_menus_path(date: @daily_menu.served_on), notice: t(".success")
    else
      # Turbo はステータスが 422 のときに、フォームの再表示を画面に反映する
      render :new, status: :unprocessable_entity
    end
  end

  def edit
  end

  def update
    # 同時に入る注文を待たせ、注文の有無を確かめてから保存するまでの間に注文が入らないようにする（ADR-0031）
    if @daily_menu.with_lock { @daily_menu.update(update_params) }
      redirect_to admin_daily_menus_path(date: @daily_menu.served_on), notice: t(".success")
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    # 更新と同じく、注文の有無を確かめる前にロックする
    if @daily_menu.with_lock { @daily_menu.destroy }
      redirect_to admin_daily_menus_path(date: @daily_menu.served_on), notice: t(".success"), status: :see_other
    else
      redirect_to edit_admin_daily_menu_path(@daily_menu), alert: t(".in_use"), status: :see_other
    end
  end

  private
    def set_daily_menu
      @daily_menu = DailyMenu.find(params[:id])
    end

    def daily_menu_params
      params.expect(daily_menu: %i[served_on bento_id max_quantity])
    end

    # 提供日は変えられないので受け取らない。注文があるときの画面は、弁当を送らない
    def update_params
      permitted = params.expect(daily_menu: %i[bento_id max_quantity])
      # 配列などは expect が黙って外すので、空が送られたものとして検証で弾く
      %i[bento_id max_quantity].each do |key|
        permitted[key] = nil if params[:daily_menu].key?(key) && !permitted.key?(key)
      end
      permitted
    end

    def set_bento_type
      @bento_type = params[:bento_type]
      return if Bento.bento_types.keys.include?(@bento_type)

      reject_unregistrable(action_name == "new" ? params[:date] : daily_menu_params[:served_on])
    end

    def registrable?(date)
      DailyMenu.registrable_dates.cover?(date) && !DailyMenu.where(served_on: date).of_type(@bento_type).exists?
    end

    def reject_unregistrable(date)
      redirect_to admin_daily_menus_path(date: (date if date.is_a?(String))),
                  alert: t("admin.daily_menus.unregistrable")
    end

    # 指定がなければ nil。日付でない値は今日にする
    def selected_date
      return unless params.key?(:date)

      cast_date(params[:date]) || Date.current
    end

    # 配列などは文字列にすると日付として読めることがあるので、文字列だけを変換する
    def cast_date(value)
      ActiveModel::Type::Date.new.cast(value) if value.is_a?(String)
    end
end
