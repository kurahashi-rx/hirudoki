require "rails_helper"

RSpec.describe "管理者の弁当", :aggregate_failures, type: :request do
  let(:admin) { create(:admin) }

  describe "GET /admin/bentos" do
    describe "未ログイン" do
      it "ログイン画面へ移る" do
        get admin_bentos_path

        expect(response).to redirect_to(admin_login_path)
      end
    end

    describe "ログイン済み" do
      before { sign_in_as_admin(admin) }

      it "表示順に並べ、同じ表示順なら登録の古い順にする" do
        [ [ "三番目の弁当", 2 ], [ "一番目の弁当", 1 ], [ "二番目の弁当", 1 ] ].each do |name, position|
          create(:bento, name: name, position: position)
        end
        get admin_bentos_path

        expect(response.body.scan(/.番目の弁当/)).to eq(%w[一番目の弁当 二番目の弁当 三番目の弁当])
      end

      it "非販売の弁当も出す" do
        create(:bento, :off_sale, name: "酢豚弁当")

        get admin_bentos_path

        expect(response).to have_http_status(200)
        expect(response.body).to include("酢豚弁当")
      end
    end
  end

  describe "GET /admin/bentos/new" do
    it "未ログインならログイン画面へ移る" do
      get new_admin_bento_path

      expect(response).to redirect_to(admin_login_path)
    end
  end

  describe "エラーと入力欄の結び付け" do
    before { sign_in_as_admin(admin) }

    def aria(selector)
      element = response.parsed_body.at_css(selector)
      [ element["aria-invalid"], element["aria-describedby"] ]
    end

    it "エラーのある欄は、エラーの文を指す" do
      post admin_bentos_path, params: { bento: { name: "", description: "あ" * 501, position: "", on_sale: "" } }

      %w[name description position].each do |attribute|
        expect(aria("#bento_#{attribute}")).to eq([ "true", "bento_#{attribute}_errors" ])
      end
      expect(aria("input[type=checkbox]")).to eq([ "true", "bento_on_sale_errors" ])
    end

    it "価格は説明とエラーの両方を、弁当タイプは選択肢のまとまりがエラーを指す" do
      post admin_bentos_path, params: { bento: { price: "" } }

      expect(aria("#bento_price")).to eq([ "true", "bento_price_hint bento_price_errors" ])
      expect(aria("fieldset")).to eq([ nil, "bento_bento_type_errors" ])
    end

    it "エラーがなければ、価格の説明だけを指す" do
      get new_admin_bento_path

      expect(response.parsed_body.css("[aria-invalid]")).to be_empty
      expect(response.parsed_body.css("form [aria-describedby]").pluck("aria-describedby")).to eq(%w[bento_price_hint])
    end
  end

  describe "POST /admin/bentos" do
    let(:valid_params) { { name: "唐揚げ弁当", bento_type: "japanese", price: "700", position: "1", on_sale: "1" } }

    def post_bento(overrides = {})
      post admin_bentos_path, params: { bento: valid_params.merge(overrides) }
    end

    describe "未ログイン" do
      it "弁当を増やさず、ログイン画面へ移る" do
        expect { post_bento }.not_to change(Bento, :count)
        expect(response).to redirect_to(admin_login_path)
      end
    end

    describe "ログイン済み" do
      before { sign_in_as_admin(admin) }

      it "正しい値なら1件増えて一覧へ移る" do
        expect { post_bento(description: "鶏の唐揚げ", on_sale: "0") }.to change(Bento, :count).by(1)

        expect(response).to redirect_to(admin_bentos_path)
        expect(Bento.last).to have_attributes(name: "唐揚げ弁当", description: "鶏の唐揚げ", bento_type: "japanese",
                                              price: 700, position: 1, on_sale: false)
      end

      it "誤った値なら増えず 422" do
        expect { post_bento(name: "", price: "-1") }.not_to change(Bento, :count)

        expect(response).to have_http_status(422)
      end

      { position: "3000000000", on_sale: "" }.each do |attribute, value|
        it "#{attribute} に #{value.inspect} を送っても 500 にならず 422" do
          expect { post_bento(attribute => value) }.not_to change(Bento, :count)

          expect(response).to have_http_status(422)
          expect(response.body).to include("bento_#{attribute}_errors")
        end
      end

      it "4つ以外のタイプは 500 にならず 422" do
        expect { post_bento(bento_type: "french") }.not_to change(Bento, :count)

        expect(response).to have_http_status(422)
        expect(response.body).to include("一覧にありません")
      end

      it "タイプが未選択のときのエラーは「入力してください」の1件だけ" do
        post admin_bentos_path, params: { bento: valid_params.except(:bento_type) }

        expect(response).to have_http_status(422)
        expect(response.body).to include("1件の入力に誤りがあります", "入力してください")
        expect(response.body).not_to include("一覧にありません")
      end
    end
  end

  describe "詳細と編集" do
    let(:bento) { create(:bento, name: "鮭の塩焼き弁当", price: 680) }

    def patch_bento(overrides)
      patch admin_bento_path(bento), params: { bento: overrides }
    end

    describe "未ログイン" do
      it "詳細と編集は、ログイン画面へ移る" do
        [ admin_bento_path(bento), edit_admin_bento_path(bento) ].each do |path|
          get path

          expect(response).to redirect_to(admin_login_path)
        end
      end

      it "更新せず、ログイン画面へ移る" do
        expect { patch_bento(name: "別の弁当") }.not_to change { bento.reload.name }
        expect(response).to redirect_to(admin_login_path)
      end
    end

    describe "ログイン済み" do
      before { sign_in_as_admin(admin) }

      { get: :admin_bento_path, patch: :admin_bento_path }.each do |verb, path|
        it "存在しない弁当への #{verb.upcase} は 404" do
          public_send(verb, public_send(path, 0), params: { bento: { name: "別の弁当" } })

          expect(response).to have_http_status(404)
        end
      end

      it "存在しない弁当の編集は 404" do
        get edit_admin_bento_path(0)

        expect(response).to have_http_status(404)
      end

      it "正しい値なら更新して詳細へ移る" do
        patch_bento(name: "焼き鮭弁当", price: "750")

        expect(response).to redirect_to(admin_bento_path(bento))
        expect(bento.reload).to have_attributes(name: "焼き鮭弁当", price: 750)
      end

      it "誤った値なら更新せず 422" do
        expect { patch_bento(name: "", price: "-1") }.not_to change { bento.reload.attributes }
        expect(response).to have_http_status(422)
      end

      { position: "3000000000", on_sale: "" }.each do |attribute, value|
        it "#{attribute} に #{value.inspect} を送っても 500 にならず 422" do
          expect { patch_bento(attribute => value) }.not_to change { bento.reload.attributes }
          expect(response).to have_http_status(422)
        end
      end

      it "献立で使われている弁当のタイプは変えられず、理由を出す" do
        create(:daily_menu, bento: bento)

        expect { patch_bento(bento_type: "western") }.not_to change { bento.reload.bento_type }
        expect(response).to have_http_status(422)
        expect(response.body).to include("献立で使われているため、弁当タイプは変えられません")
      end

      it "価格や弁当名を変えても、すでにある注文の金額は変わらない" do
        order = create(:order, daily_menu: create(:daily_menu, bento: bento))

        expect { patch_bento(name: "焼き鮭弁当", price: "750") }
          .not_to change { order.reload.attributes.values_at("unit_price", "total_price") }
        expect(bento.reload.price).to eq(750)
      end
    end
  end

  describe "削除と販売切替" do
    let!(:bento) { create(:bento, name: "油淋鶏弁当") }

    def patch_sale(value, id: bento.id)
      patch admin_bento_sale_path(id), params: { on_sale: value }
    end

    describe "未ログイン" do
      it "削除せず、ログイン画面へ移る" do
        expect { delete admin_bento_path(bento) }.not_to change(Bento, :count)
        expect(response).to redirect_to(admin_login_path)
      end

      it "切り替えず、ログイン画面へ移る" do
        expect { patch_sale("false") }.not_to change { bento.reload.on_sale }
        expect(response).to redirect_to(admin_login_path)
      end
    end

    describe "ログイン済み" do
      before { sign_in_as_admin(admin) }

      it "献立で使われていない弁当は削除して、一覧へ移る" do
        expect { delete admin_bento_path(bento) }.to change(Bento, :count).by(-1)
        expect(response).to redirect_to(admin_bentos_path)
        expect(flash[:notice]).to eq("「油淋鶏弁当」を削除しました")
      end

      it "献立で使われている弁当は削除せず、詳細で理由を出す" do
        create(:daily_menu, bento: bento)

        expect { delete admin_bento_path(bento) }.not_to change(Bento, :count)
        expect(response).to redirect_to(admin_bento_path(bento))
        expect(flash[:alert]).to start_with("献立か注文で使われているため削除できません")
      end

      it "削除の二重送信は 404" do
        delete admin_bento_path(bento)
        delete admin_bento_path(bento)

        expect(response).to have_http_status(404)
      end

      it "非販売にする操作は、2回届いても非販売のまま" do
        2.times { patch_sale("false") }

        expect(bento.reload.on_sale).to be(false)
        expect(response).to redirect_to(admin_bento_path(bento))
        expect(flash[:notice]).to eq("非販売にしました")
      end

      it "販売を再開できる" do
        bento.update!(on_sale: false)

        patch_sale("true")

        expect(bento.reload.on_sale).to be(true)
        expect(flash[:notice]).to eq("販売を再開しました")
      end

      it "献立や注文があっても切り替えられる" do
        create(:order, daily_menu: create(:daily_menu, bento: bento))

        expect { patch_sale("false") }.to change { bento.reload.on_sale }.to(false)
      end

      [ nil, "", "abc", "0" ].each do |value|
        it "#{value.inspect} は、何も変えず 422" do
          bento.update!(on_sale: false)

          expect { patch_sale(value) }.not_to change { bento.reload.on_sale }
          expect(response).to have_http_status(422)
        end
      end

      def post_order
        daily_menu = create(:daily_menu, bento: bento, served_on: Date.current.next_day)
        params = { quantity: "1", delivery_area_id: create(:delivery_area).id, delivery_address: "1-2-3" }
        sign_in_as_user(create(:user))
        post orders_path, params: { order: params.merge(daily_menu_id: daily_menu.id, seen_bento_id: bento.id) }
      end

      it "非販売にすると注文できない" do
        patch_sale("false")

        expect { post_order }.not_to change(Order, :count)
        expect(response).to have_http_status(422)
      end

      it "存在しない弁当の切り替えは 404" do
        patch_sale("false", id: 0)

        expect(response).to have_http_status(404)
      end

      it "非販売にすると利用者の献立一覧に出ず、注文と献立は残る" do
        order = create(:order, daily_menu: create(:daily_menu, bento: bento, served_on: Date.current.next_day))
        patch_sale("false")

        get menus_path(date: Date.current.next_day)

        expect(response.body).not_to include("油淋鶏弁当")
        expect(order.reload.daily_menu.bento).to eq(bento)
      end
    end
  end

  describe "画像" do
    include ActiveJob::TestHelper

    let!(:bento) { create(:bento, image: upload(image_path("old.jpg"))) }

    before { sign_in_as_admin(admin) }

    def patch_bento(params)
      patch admin_bento_path(bento), params: { bento: params }
    end

    def filename
      bento.reload.image.filename.to_s
    end

    it "登録のときに画像を付けられる" do
      params = { name: "唐揚げ弁当", bento_type: "japanese", price: "700", position: "1",
                 image: upload(image_path) }

      post admin_bentos_path, params: { bento: params }

      expect(Bento.last.image).to be_attached
    end

    it "画像を選ばずに更新すると、今の画像のまま" do
      patch_bento(name: "焼き鮭弁当")

      expect(filename).to eq("old.jpg")
    end

    [ "", "abc" ].each do |value|
      it "ファイルでない値 #{value.inspect} は無視して、今の画像を残す" do
        patch_bento(name: "焼き鮭弁当", image: value)

        expect(response).to redirect_to(admin_bento_path(bento))
        expect(filename).to eq("old.jpg")
      end
    end

    it "選ぶと差し替えて、古い画像は消す" do
      perform_enqueued_jobs { patch_bento(image: upload(image_path("new.png"), "image/png")) }

      expect(filename).to eq("new.png")
      expect(ActiveStorage::Blob.where(filename: "old.jpg")).to be_empty
    end

    it "弁当を削除すると画像も消す" do
      perform_enqueued_jobs { delete admin_bento_path(bento) }

      expect(ActiveStorage::Blob.count).to eq(0)
    end

    it "弾く画像は保存せず、今の画像を残して 422" do
      patch_bento(image: upload(text_path("broken.jpg")))

      expect(response).to have_http_status(422)
      expect(response.body).to include("bento_image_errors", "画像は保存できていません")
      expect(filename).to eq("old.jpg")
    end

    it "ほかの項目の誤りで戻るとき、選んだ画像は選び直すように知らせる" do
      patch_bento(name: "", image: upload(image_path("new.png"), "image/png"))

      expect(response.body).to include("画像は保存できていません。もう一度選んでください")
      expect(filename).to eq("old.jpg")
    end

    it "画像を選んでいないときは、選び直しを出さない" do
      patch_bento(name: "")

      expect(response.body).not_to include("画像は保存できていません")
    end

    it "ファイル名に NUL 文字があると、何も変えず 422" do
      # Rack::Test は NUL を含む名前を直接は作れないので、送るときの名前を差し替える
      file = upload(image_path)
      allow(file).to receive(:original_filename).and_return("nul\u0000.jpg")

      expect { patch_bento(name: "焼き鮭弁当", image: file) }.not_to change { bento.reload.name }
      expect(response).to have_http_status(422)
      expect(response.body).to be_empty
    end
  end

  describe "改ざんされた送信" do
    let!(:bento) { create(:bento) }

    before { sign_in_as_admin(admin) }

    # Rack::Test は UTF-8 でないファイル名を作れないので、multipart の本文を直接組み立てる
    def patch_with_filename(filename)
      body = [ "--x", %(Content-Disposition: form-data; name="bento[image]"; filename="#{filename}"),
               "Content-Type: image/jpeg", "", File.binread(image_path), "--x--", "" ]
      patch admin_bento_path(bento), params: body.map(&:b).join("\r\n"),
                                     headers: { "CONTENT_TYPE" => "multipart/form-data; boundary=x" }
    end

    it "ファイル名が UTF-8 でないと、何も変えず 422" do
      expect { patch_with_filename("\xFF.jpg".b) }.not_to change(ActiveStorage::Blob, :count)
      expect(response).to have_http_status(422)
    end

    it "日本語のファイル名は受け付ける" do
      patch_with_filename("弁当.jpg")

      expect(bento.reload.image.filename.to_s).to eq("弁当.jpg")
    end

    %i[name description on_sale].each do |field|
      it "#{field} にファイルを送ると、何も変えず 422" do
        expect { patch admin_bento_path(bento), params: { bento: { field => upload(image_path) } } }
          .not_to change { bento.reload.attributes }
        expect(response).to have_http_status(422)
      end
    end

    it "登録でも、説明にファイルを送ると増えず 422" do
      params = { name: "唐揚げ弁当", bento_type: "japanese", price: "700", position: "1",
                 description: upload(image_path) }

      expect { post admin_bentos_path, params: { bento: params } }.not_to change(Bento, :count)
      expect(response).to have_http_status(422)
    end
  end

  describe "弁当タイプの絞り込み" do
    before do
      sign_in_as_admin(admin)
      create(:bento, name: "和食の弁当", position: 3)
      create(:bento, :chinese, name: "中華の弁当その2", position: 2)
      create(:bento, :chinese, name: "中華の弁当その1", position: 1)
    end

    def names
      response.parsed_body.css("li h2").map(&:text)
    end

    it "選んだタイプだけを、表示順に出す" do
      get admin_bentos_path(bento_type: "chinese")

      expect(names).to eq(%w[中華の弁当その1 中華の弁当その2])
    end

    [ nil, "french", [ "chinese" ] ].each do |value|
      it "#{value.inspect} は「すべて」にする" do
        get admin_bentos_path(bento_type: value)

        expect(names.size).to eq(3)
      end
    end

    it "弁当が1件もなければ、タイプを選んでいても登録がないことを出す" do
      Bento.destroy_all

      get admin_bentos_path(bento_type: "chinese")

      expect(response.body).to include("まだ弁当が登録されていません")
    end

    it "該当がなければ、そのことを出す" do
      get admin_bentos_path(bento_type: "healthy")

      expect(response.body).to include("該当する弁当はありません")
    end
  end
end
