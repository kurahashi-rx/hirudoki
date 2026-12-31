class Admin::BentosController < Admin::BaseController
  before_action :set_bento, only: %i[show edit update destroy]
  before_action :reject_files_in_text_fields, only: %i[create update]

  def index
    # 4タイプ以外の値は「すべて」にする
    @bento_type = params[:bento_type] if Bento.bento_types.keys.include?(params[:bento_type])
    @bentos = Bento.ordered.with_attached_image
    @bentos = @bentos.where(bento_type: @bento_type) if @bento_type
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

    # 文字の欄にファイルを送られると、オブジェクトを文字にしたものが保存されるので弾く
    def reject_files_in_text_fields
      fields = params[:bento]
      return unless fields.respond_to?(:except)

      head :unprocessable_entity if fields.except(:image).values.any?(ActionDispatch::Http::UploadedFile)
    end

    def bento_params
      permitted = params.expect(bento: %i[name description bento_type price position on_sale image])
      # ファイルでない値は無視する。文字列は署名付きの ID とみなされて 500 になり、空文字は今の画像を消す
      permitted.delete(:image) unless permitted[:image].is_a?(ActionDispatch::Http::UploadedFile)
      permitted
    end
end
