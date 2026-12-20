class Admin::BentosController < Admin::BaseController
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

  private
    def bento_params
      params.expect(bento: %i[name description bento_type price position on_sale])
    end
end
