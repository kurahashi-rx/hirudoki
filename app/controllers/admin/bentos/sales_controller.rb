# 弁当の販売／非販売の切り替え。反転ではなく切り替え先の値を受け取り、二重に送られても戻らないようにする
class Admin::Bentos::SalesController < Admin::BaseController
  def update
    bento = Bento.find(params[:bento_id])
    # "abc" なども真偽値にすると true になるので、2つの文字列だけを受け付ける
    return head :unprocessable_entity unless %w[true false].include?(params[:on_sale])

    bento.update!(on_sale: params[:on_sale])
    redirect_to admin_bento_path(bento), notice: t(bento.on_sale? ? ".resumed" : ".stopped"), status: :see_other
  end
end
