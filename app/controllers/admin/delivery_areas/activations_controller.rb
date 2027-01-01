# 配達エリアの有効／無効の切り替え。反転ではなく切り替え先の値を受け取り、二重に送られても戻らないようにする
class Admin::DeliveryAreas::ActivationsController < Admin::BaseController
  def update
    delivery_area = DeliveryArea.find(params[:delivery_area_id])
    # "abc" なども真偽値にすると true になるので、2つの文字列だけを受け付ける
    return head :unprocessable_entity unless %w[true false].include?(params[:active])

    delivery_area.update!(active: params[:active])
    redirect_to admin_delivery_areas_path, status: :see_other,
                notice: t(delivery_area.active? ? ".activated" : ".deactivated", name: delivery_area.name)
  end
end
