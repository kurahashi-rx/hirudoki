require "rails_helper"

RSpec.describe "注文", :aggregate_failures, type: :request do
  before { travel_to Time.zone.local(2027, 1, 5, 9, 0) }

  let(:user) { create(:user) }
  let(:daily_menu) { create(:daily_menu) }
  let(:area) { create(:delivery_area) }

  def order_params(**overrides)
    { order: { daily_menu_id: daily_menu.id, seen_bento_id: daily_menu.bento_id, quantity: "1", delivery_area_id: area.id,
               delivery_address: "1-2-3", **overrides } }
  end

  def page
    Nokogiri::HTML5(response.body)
  end

  def quantity_options
    page.css("select[name='order[quantity]'] option").map(&:text)
  end

  def selected_area
    page.at("select[name='order[delivery_area_id]'] option[selected]")&.text
  end

  def address_value
    page.at("input[name='order[delivery_address]']")["value"].to_s
  end

  describe "ログインしていないとき" do
    it "画面を開くとログイン画面へ移り、ログイン後に選んだ献立の注文へ戻る" do
      get new_order_path(daily_menu_id: daily_menu.id)
      expect(response).to redirect_to(login_path)

      sign_in_as_user(user)

      expect(response).to redirect_to(new_order_path(daily_menu_id: daily_menu.id))
    end

    it "送信しても注文しない" do
      expect { post orders_path, params: order_params }.not_to change(Order, :count)
      expect(response).to redirect_to(login_path)
    end
  end

  describe "ログイン中" do
    before { sign_in_as_user(user) }

    # 過去の注文は、開く献立と重ならないように前の日にする
    def past_menu
      create(:daily_menu, served_on: Date.new(2027, 1, 6))
    end

    def open_form
      get new_order_path(daily_menu_id: daily_menu.id)
    end

    let(:tampered) do
      [ { quantity: "abc" }, { quantity: "3000000000" }, { delivery_area_id: "0" },
        { delivery_area_id: "3000000000000000000000" }, { delivery_address: "あ" * 201 } ]
    end

    it "個数の選択肢は、残数までにする" do
      daily_menu.update!(max_quantity: 2)

      open_form

      expect(quantity_options).to eq([ "1個", "2個" ])
    end

    it "個数の選択肢は、同じ日にあと注文できる数までにする" do
      daily_menu.update!(max_quantity: 5)
      create(:order, user: user, daily_menu: daily_menu, quantity: 1)

      open_form

      expect(quantity_options).to eq([ "1個", "2個" ])
    end

    it "注文がなければ、配達エリアと住所は空にする" do
      area

      open_form

      expect(selected_area).to be_nil
      expect(address_value).to eq("")
    end

    def create_old_and_new_orders
      create(:order, user: user, daily_menu: past_menu, delivery_address: "古い住所", created_at: 2.days.ago)
      create(:order, user: user, delivery_area: area, delivery_address: "新しい住所", status: "canceled",
                     daily_menu: create(:daily_menu, served_on: Date.new(2027, 1, 7)), created_at: 1.day.ago)
    end

    it "作成日時が最新の注文のエリアと住所を、ステータスを問わず入れる" do
      create_old_and_new_orders

      open_form

      expect(selected_area).to eq(area.name)
      expect(address_value).to eq("新しい住所")
    end

    def create_own_and_newer_other_orders
      create(:order, user: user, daily_menu: past_menu, delivery_area: area, delivery_address: "自分の住所",
                     created_at: 2.days.ago)
      create(:order, daily_menu: daily_menu, delivery_address: "他人の住所", created_at: 1.day.ago)
    end

    it "[order-R16] ほかの利用者の新しい注文は、初期値に入れない" do
      create_own_and_newer_other_orders

      open_form

      expect(selected_area).to eq(area.name)
      expect(address_value).to eq("自分の住所")
    end

    it "直近のエリアが無効なら、エリアだけ未選択にする" do
      create(:order, user: user, daily_menu: past_menu, delivery_area: create(:delivery_area, :inactive),
                     delivery_address: "前の住所")

      open_form

      expect(selected_area).to be_nil
      expect(address_value).to eq("前の住所")
    end

    it "配達エリアの選択肢には、有効なエリアだけを出す" do
      area
      create(:delivery_area, :inactive, name: "港区南青山")

      open_form

      expect(page.css("select[name='order[delivery_area_id]'] option").map(&:text))
        .to eq([ "選択してください", area.name ])
    end

    it "存在しない献立の画面は404にする" do
      [ 0, "abc", [ daily_menu.id ], nil ].each do |id|
        get new_order_path(daily_menu_id: id)
        expect(response).to have_http_status(:not_found), id.inspect
      end
    end

    it "存在しない献立への送信は404にする" do
      post orders_path, params: order_params(daily_menu_id: 0)
      expect(response).to have_http_status(:not_found)
    end

    it "注文のまとまりの形がおかしい送信は、500にせず400にする" do
      [ "abc", [ "abc" ], nil ].each do |order|
        post orders_path, params: { order: order }

        expect(response).to have_http_status(:bad_request), order.inspect
      end
    end

    it "有効な配達エリアがなければ、選択肢は「選択してください」だけにする" do
      open_form

      expect(page.css("select[name='order[delivery_area_id]'] option").map(&:text)).to eq([ "選択してください" ])
    end

    it "送られた金額、利用者、ステータス、定期注文設定は使わない" do
      post orders_path, params: order_params(unit_price: 1, unit_discount: 1, total_price: 1,
                                             user_id: create(:user).id, status: "received", recurring_order_id: 1)

      expect(response).to redirect_to(mypage_path)
      expect(Order.sole).to have_attributes(user_id: user.id, status: "ordered", recurring_order_id: nil,
                                            unit_price: 680, unit_discount: 0, total_price: 734)
    end


    it "改ざんされた値は、保存せず422で出し直す" do
      tampered.each do |overrides|
        post orders_path, params: order_params(**overrides)

        expect(response).to have_http_status(:unprocessable_entity), overrides.inspect
      end
      expect(Order.count).to eq(0)
    end

    it "住所にファイルを送ると、注文せず 422" do
      file = Rack::Test::UploadedFile.new(StringIO.new("1-2-3"), "text/plain", original_filename: "a.txt")

      expect { post orders_path, params: order_params(delivery_address: file) }.not_to change(Order, :count)
      expect(response).to have_http_status(:unprocessable_entity)
    end

    it "画面を開いている間に残数が減ったら、入力を残して伝える" do
      daily_menu.update!(max_quantity: 1)

      post orders_path, params: order_params(quantity: "2")

      expect(response).to have_http_status(:unprocessable_entity)
      expect(response.body).to include("残りが1個になりました。個数を減らしてください")
      expect(address_value).to eq("1-2-3")
    end

    # 画面を開いてから送信するまでの間に、献立の弁当を変える
    def submit_after_bento_change
      open_form
      seen_bento_id = page.at("input[name='order[seen_bento_id]']")["value"]
      daily_menu.update!(bento: create(:bento))
      post orders_path, params: order_params(seen_bento_id: seen_bento_id)
    end

    it "画面を開いている間に献立の弁当が変わったら、注文せず、選び直してもらう" do
      expect { submit_after_bento_change }.not_to change(Order, :count)

      expect(response).to have_http_status(:unprocessable_entity)
      expect(response.body).to include("献立が変わりました。献立一覧から選び直してください")
      expect(page.css("select")).to be_empty
    end

    it "見ていた弁当が配列で届いても、500にせず422にする" do
      post orders_path, params: order_params(seen_bento_id: [ daily_menu.bento_id ])

      expect(response).to have_http_status(:unprocessable_entity)
    end

    it "送信したときに1個も注文できなければ、入力欄を出さない" do
      daily_menu.update!(max_quantity: 0)

      post orders_path, params: order_params

      expect(response).to have_http_status(:unprocessable_entity)
      expect(response.body).to include("売り切れました")
      expect(page.css("select")).to be_empty
    end
  end
end
