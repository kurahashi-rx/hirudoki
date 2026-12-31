require "rails_helper"

RSpec.describe "注文の詳細", :aggregate_failures, type: :request do
  before { travel_to Time.zone.local(2027, 1, 5, 9, 0) }

  let(:user) { create(:user) }
  let(:order) { create(:order, user: user) }

  # 見出し（dt）と値（dd）の組
  def details
    Nokogiri::HTML5(response.body).css("main dl > div").to_h { |row| [ row.at("dt").text.squish, row.at("dd").text.squish ] }
  end

  describe "ログインしていないとき（R13）" do
    it "ログイン画面へ移り、ログイン後に開こうとした詳細へ戻る" do
      get order_path(order)
      expect(response).to redirect_to(login_path)

      sign_in_as_user(user)

      expect(response).to redirect_to(order_path(order))
    end

    it "管理者のログインでは使えない" do
      sign_in_as_admin(create(:admin))

      get order_path(order)

      expect(response).to redirect_to(login_path)
    end
  end

  describe "ログイン中" do
    before { sign_in_as_user(user) }

    it "自分の注文は開ける（R7）" do
      get order_path(order)

      expect(response).to have_http_status(:ok)
    end

    it "ほかの利用者の注文は 404（R7）" do
      get order_path(create(:order))

      expect(response).to have_http_status(:not_found)
    end

    it "存在しない番号は 404（R7）" do
      [ "0", "abc", "3000000000000000000000" ].each do |id|
        get "/orders/#{id}"

        expect(response).to have_http_status(:not_found), id
      end
    end

    it "弁当の価格を変えても、控えた単価と合計を出す（R8）" do
      # 画面で計算し直していないことを確かめるため、計算では出ない合計にする
      order.update!(total_price: 700)
      order.daily_menu.bento.update!(price: 999)

      get order_path(order)

      expect(details).to include("単価" => "680円（税抜）", "合計" => "700円（税込）")
    end

    it "割引単価が0円なら、割引の行を出さない（R9）" do
      get order_path(order)

      expect(details).not_to have_key("割引")
    end

    it "割引単価が1円以上なら、控えた値を出す（R9）" do
      [ 1, 50 ].each do |discount|
        order.update!(unit_discount: discount)

        get order_path(order)

        expect(details).to include("割引" => "1個 #{discount}円引き")
      end
    end
  end
end
