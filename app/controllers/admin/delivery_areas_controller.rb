class Admin::DeliveryAreasController < Admin::BaseController
  def index
    @delivery_areas = DeliveryArea.ordered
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

  private
    def delivery_area_params
      params.expect(delivery_area: %i[name postal_code active])
    end
end
