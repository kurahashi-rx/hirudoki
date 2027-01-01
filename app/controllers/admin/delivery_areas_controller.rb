class Admin::DeliveryAreasController < Admin::BaseController
  before_action :set_delivery_area, only: %i[edit update destroy]

  def index
    @delivery_areas = DeliveryArea.ordered
    # 1件ずつ調べると問い合わせが増えるので、まとめて調べる
    @unused_ids = DeliveryArea.unused.ids
  end

  def new
    @delivery_area = DeliveryArea.new
  end

  def create
    @delivery_area = DeliveryArea.new(delivery_area_params)

    if @delivery_area.save
      redirect_to admin_delivery_areas_path, notice: t(".success")
    else
      # Turbo はステータスが 422 のときに、フォームの再表示を画面に反映する
      render :new, status: :unprocessable_entity
    end
  end

  def edit
  end

  def update
    if @delivery_area.update(delivery_area_params)
      redirect_to admin_delivery_areas_path, notice: t(".success")
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    if @delivery_area.destroy
      redirect_to admin_delivery_areas_path, notice: t(".success", name: @delivery_area.name), status: :see_other
    else
      # 無効のエリアには「無効にする」のボタンがないので、案内を付けない
      alert = t(@delivery_area.active? ? ".in_use_active" : ".in_use", name: @delivery_area.name)
      redirect_to admin_delivery_areas_path, alert: alert, status: :see_other
    end
  end

  private
    def set_delivery_area
      @delivery_area = DeliveryArea.find(params[:id])
    end

    def delivery_area_params
      params.expect(delivery_area: %i[name postal_code active])
    end
end
