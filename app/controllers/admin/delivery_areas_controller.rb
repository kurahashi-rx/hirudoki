class Admin::DeliveryAreasController < Admin::BaseController
  before_action :set_delivery_area, only: %i[edit update]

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

  def edit
  end

  def update
    if @delivery_area.update(delivery_area_params)
      redirect_to admin_delivery_areas_path, notice: t(".success")
    else
      render :edit, status: :unprocessable_entity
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
