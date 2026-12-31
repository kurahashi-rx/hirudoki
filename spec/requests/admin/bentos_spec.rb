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
end
