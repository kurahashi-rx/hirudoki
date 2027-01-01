require "rails_helper"

RSpec.describe "管理者の配達エリア", :aggregate_failures, type: :request do
  let(:admin) { create(:admin) }

  def expect_to_require_login
    expect(response).to redirect_to(admin_login_path)
    follow_redirect!
    expect(response.body).to include("ログインしてください")
  end

  describe "GET /admin/delivery_areas" do
    it "未ログインならログイン画面へ移る" do
      get admin_delivery_areas_path

      expect_to_require_login
    end

    it "ログイン済みなら、郵便番号の小さい順に出す" do
      sign_in_as_admin(admin)
      %w[1500041 0600000 1070062].each { |postal_code| create(:delivery_area, postal_code: postal_code) }

      get admin_delivery_areas_path

      expect(response).to have_http_status(200)
      expect(response.body.scan(/〒\d{3}-\d{4}/)).to eq(%w[〒060-0000 〒107-0062 〒150-0041])
    end
  end

  describe "GET /admin/delivery_areas/new" do
    it "未ログインならログイン画面へ移る" do
      get new_admin_delivery_area_path

      expect_to_require_login
    end

    it "ログイン済みなら開ける" do
      sign_in_as_admin(admin)

      get new_admin_delivery_area_path

      expect(response).to have_http_status(200)
    end
  end

  describe "POST /admin/delivery_areas" do
    let(:valid_params) { { name: "渋谷区神南", postal_code: "150-0041", active: "1" } }

    def post_delivery_area(overrides = {})
      post admin_delivery_areas_path, params: { delivery_area: valid_params.merge(overrides) }
    end

    describe "未ログイン" do
      it "増やさず、ログイン画面へ移る" do
        expect { post_delivery_area }.not_to change(DeliveryArea, :count)
        expect_to_require_login
      end
    end

    describe "ログイン済み" do
      before { sign_in_as_admin(admin) }

      it "正しい値なら1件増えて、送った値で保存する" do
        expect { post_delivery_area(active: "0") }.to change(DeliveryArea, :count).by(1)

        expect(response).to redirect_to(admin_delivery_areas_path)
        expect(DeliveryArea.last).to have_attributes(name: "渋谷区神南", postal_code: "1500041", active: false)
      end

      it "誤った値なら増えず 422" do
        expect { post_delivery_area(name: "", postal_code: "150004") }.not_to change(DeliveryArea, :count)

        expect(response).to have_http_status(422)
      end

      %i[name postal_code].each do |attribute|
        it "#{attribute} にファイルを送られても、増えず 422" do
          file = Rack::Test::UploadedFile.new(StringIO.new("1500042"), "text/plain", original_filename: "a.txt")

          expect { post_delivery_area(attribute => file) }.not_to change(DeliveryArea, :count)
          expect(response).to have_http_status(422)
        end
      end

      it "エラーのある欄は、エラーの文を指す（郵便番号は説明も）" do
        post_delivery_area(name: "", postal_code: "", active: "")

        described_by = response.parsed_body.css("[aria-invalid=true]").pluck("aria-describedby")
        expect(described_by).to eq([ "delivery_area_name_errors",
                                     "delivery_area_postal_code_hint delivery_area_postal_code_errors",
                                     "delivery_area_active_errors" ])
      end

      it "有効フラグが空でも 500 にならず 422" do
        expect { post_delivery_area(active: "") }.not_to change(DeliveryArea, :count)

        expect(response).to have_http_status(422)
        expect(response.body).to include("delivery_area_active_errors")
      end

      it "郵便番号が重複すると増えず 422 で、郵便番号の欄にエラーを出す" do
        create(:delivery_area, postal_code: "1500041")

        expect { post_delivery_area }.not_to change(DeliveryArea, :count)

        expect(response).to have_http_status(422)
        expect(response.parsed_body.at_css("#delivery_area_postal_code_errors").text)
          .to include("郵便番号はすでに存在します")
      end
    end
  end

  describe "編集" do
    let!(:delivery_area) { create(:delivery_area, name: "渋谷区神南", postal_code: "1500041") }

    def patch_delivery_area(overrides)
      patch admin_delivery_area_path(delivery_area), params: { delivery_area: overrides }
    end

    describe "未ログイン" do
      it "編集の画面は、ログイン画面へ移る" do
        get edit_admin_delivery_area_path(delivery_area)

        expect_to_require_login
      end

      it "更新せず、ログイン画面へ移る" do
        expect { patch_delivery_area(name: "別のエリア") }.not_to change { delivery_area.reload.name }
        expect_to_require_login
      end
    end

    describe "ログイン済み" do
      before { sign_in_as_admin(admin) }

      it "正しい値なら更新して一覧へ移る" do
        patch_delivery_area(name: "渋谷区宇田川町", postal_code: "150-0042", active: "0")

        expect(response).to redirect_to(admin_delivery_areas_path)
        expect(delivery_area.reload).to have_attributes(name: "渋谷区宇田川町", postal_code: "1500042", active: false)
      end

      it "誤った値なら更新せず 422" do
        expect { patch_delivery_area(name: "", postal_code: "150004", active: "") }
          .not_to change { delivery_area.reload.attributes }
        expect(response).to have_http_status(422)
      end

      %i[name postal_code].each do |attribute|
        it "#{attribute} にファイルを送られても、更新せず 422" do
          file = Rack::Test::UploadedFile.new(StringIO.new("1500042"), "text/plain", original_filename: "a.txt")

          expect { patch_delivery_area(attribute => file) }.not_to change { delivery_area.reload.attributes }
          expect(response).to have_http_status(422)
        end
      end

      it "存在しないエリアの編集と更新は 404" do
        get edit_admin_delivery_area_path(0)
        expect(response).to have_http_status(404)

        patch admin_delivery_area_path(0), params: { delivery_area: { name: "別のエリア" } }
        expect(response).to have_http_status(404)
      end

      it "注文で使われていても変えられ、注文の中身はそのまま" do
        order = create(:order, delivery_area: delivery_area)

        expect { patch_delivery_area(name: "渋谷区宇田川町", postal_code: "1500042") }
          .not_to change { order.reload.attributes }
        expect(delivery_area.reload).to have_attributes(name: "渋谷区宇田川町", postal_code: "1500042")
      end

      it "すでにある注文の画面にも、新しいエリア名を出す" do
        order = create(:order, delivery_area: delivery_area)
        patch_delivery_area(name: "渋谷区宇田川町")

        sign_in_as_user(order.user)
        get order_path(order)

        expect(response.body).to include("渋谷区宇田川町")
      end

      it "定期注文設定で使われていても変えられる" do
        create(:recurring_order, delivery_area: delivery_area)

        expect { patch_delivery_area(name: "渋谷区宇田川町", postal_code: "1500042") }
          .to change { delivery_area.reload.attributes.values_at("name", "postal_code") }
          .to([ "渋谷区宇田川町", "1500042" ])
      end
    end
  end

  describe "有効切替" do
    let!(:delivery_area) { create(:delivery_area, name: "渋谷区神南") }

    def patch_activation(value, id: delivery_area.id)
      patch admin_delivery_area_activation_path(id), params: { active: value }
    end

    it "未ログインなら切り替えず、ログイン画面へ移る" do
      expect { patch_activation("false") }.not_to change { delivery_area.reload.active }
      expect_to_require_login
    end

    describe "ログイン済み" do
      before { sign_in_as_admin(admin) }

      it "無効にする操作は、2回届いても無効のまま" do
        2.times { patch_activation("false") }

        expect(delivery_area.reload.active).to be(false)
        expect(response).to redirect_to(admin_delivery_areas_path)
        expect(flash[:notice]).to eq("「渋谷区神南」を無効にしました")
      end

      it "有効に戻せる" do
        delivery_area.update!(active: false)

        patch_activation("true")

        expect(delivery_area.reload.active).to be(true)
        expect(flash[:notice]).to eq("「渋谷区神南」を有効にしました")
      end

      [ nil, "", "abc", "0" ].each do |value|
        it "#{value.inspect} は、何も変えず 422" do
          delivery_area.update!(active: false)

          expect { patch_activation(value) }.not_to change { delivery_area.reload.active }
          expect(response).to have_http_status(422)
        end
      end

      it "存在しないエリアの切り替えは 404" do
        patch_activation("false", id: 0)

        expect(response).to have_http_status(404)
      end

      it "注文で使われていても無効にでき、注文は残る" do
        order = create(:order, delivery_area: delivery_area)

        expect { patch_activation("false") }.to change { delivery_area.reload.active }.to(false)
        expect(order.reload.delivery_area).to eq(delivery_area)
      end

      it "定期注文設定で使われていても無効にでき、設定は残る" do
        recurring_order = create(:recurring_order, delivery_area: delivery_area)

        expect { patch_activation("false") }.to change { delivery_area.reload.active }.to(false)
        expect(recurring_order.reload).to have_attributes(delivery_area: delivery_area, active: true)
      end
    end

    describe "利用者の注文" do
      let(:daily_menu) { create(:daily_menu, served_on: Date.current.next_day) }

      # 管理者のログインは、利用者のログインで切れるので、毎回ログインし直す
      def switch_to(value)
        sign_in_as_admin(admin)
        patch_activation(value)
        sign_in_as_user(create(:user))
      end

      def area_options
        get new_order_path(daily_menu_id: daily_menu.id)
        response.parsed_body.css("select[name='order[delivery_area_id]'] option").map(&:text)
      end

      it "無効にすると選択肢から消え、有効に戻すとまた出る" do
        switch_to("false")
        expect(area_options).to eq([ "選択してください" ])

        switch_to("true")
        expect(area_options).to eq([ "選択してください", "渋谷区神南" ])
      end

      it "無効にしたエリアを送っても、注文できない" do
        switch_to("false")
        params = { daily_menu_id: daily_menu.id, seen_bento_id: daily_menu.bento_id, quantity: "1",
                   delivery_area_id: delivery_area.id, delivery_address: "1-2-3" }

        expect { post orders_path, params: { order: params } }.not_to change(Order, :count)
        expect(response).to have_http_status(422)
      end
    end
  end

  describe "削除" do
    let!(:delivery_area) { create(:delivery_area, name: "渋谷区神南") }

    def delete_delivery_area
      delete admin_delivery_area_path(delivery_area)
    end

    it "未ログインなら削除せず、ログイン画面へ移る" do
      expect { delete_delivery_area }.not_to change(DeliveryArea, :count)
      expect_to_require_login
    end

    describe "ログイン済み" do
      before { sign_in_as_admin(admin) }

      it "使われていないエリアは削除して、一覧へ移る" do
        expect { delete_delivery_area }.to change(DeliveryArea, :count).by(-1)
        expect(response).to redirect_to(admin_delivery_areas_path)
        expect(flash[:notice]).to eq("「渋谷区神南」を削除しました")
      end

      it "使われている有効なエリアは削除せず、理由と「無効にする」の案内を出す" do
        create(:order, delivery_area: delivery_area)

        expect { delete_delivery_area }.not_to change(DeliveryArea, :count)
        expect(response).to redirect_to(admin_delivery_areas_path)
        expect(flash[:alert]).to eq("「渋谷区神南」は注文か定期注文で使われているため削除できません。" \
                                    "配達をやめる場合は「無効にする」を押してください")
      end

      it "使われている無効のエリアは削除せず、理由だけを出す" do
        delivery_area.update!(active: false)
        create(:recurring_order, delivery_area: delivery_area)

        expect { delete_delivery_area }.not_to change(DeliveryArea, :count)
        expect(flash[:alert]).to eq("「渋谷区神南」は注文か定期注文で使われているため削除できません")
      end

      it "削除の二重送信は 404" do
        2.times { delete_delivery_area }

        expect(response).to have_http_status(404)
      end
    end
  end
end
