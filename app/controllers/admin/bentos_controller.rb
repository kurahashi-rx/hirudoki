class Admin::BentosController < Admin::BaseController
  before_action :set_bento, only: %i[show edit update destroy]

  def index
    @bentos = Bento.ordered
  end

  def new
    @bento = Bento.new(position: Bento.count + 1)
  end

  def create
    @bento = Bento.new(bento_params)

    if @bento.save
      redirect_to admin_bentos_path, notice: t(".success")
    else
      # Turbo はステータスが 422 のときに、フォームの再表示を画面に反映する
      render :new, status: :unprocessable_entity
    end
  end

  def show
  end

  def edit
  end

  def update
    if @bento.update(bento_params)
      redirect_to admin_bento_path(@bento), notice: t(".success")
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    if @bento.destroy
      redirect_to admin_bentos_path, notice: t(".success", name: @bento.name), status: :see_other
    else
      redirect_to admin_bento_path(@bento), alert: t(".in_use"), status: :see_other
    end
  end

  private
    def set_bento
      @bento = Bento.find(params[:id])
    end

    def bento_params
      params.expect(bento: %i[name description bento_type price position on_sale])
    end
end
