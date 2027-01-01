require "rails_helper"

RSpec.describe "管理者の日別献立", :aggregate_failures, type: :request do
  let(:admin) { create(:admin) }

  # 水曜。翌月は年をまたいで 2027年1月になる
  before { travel_to Time.zone.local(2026, 12, 30, 12, 0) }

  # 献立の行をロックする SQL が、注文を調べる SQL より前に出ること
  def expect_to_lock_before_checking_orders(&)
    statements = []
    record = ->(event) { statements << event.payload[:sql] }
    ActiveSupport::Notifications.subscribed(record, "sql.active_record", &)

    lock = statements.index { |sql| sql.match?(/FROM "daily_menus".*FOR UPDATE/) }
    expect(lock).to be < statements.index { |sql| sql.include?('FROM "orders"') }
  end

  describe "GET /admin/daily_menus" do
    # 選んだ日の献立の見出し
    def selected_heading
      response.parsed_body.at_css("#day_menus h2").text.squish
    end

    it "未ログインならログイン画面へ移る" do
      get admin_daily_menus_path

      expect(response).to redirect_to(admin_login_path)
      follow_redirect!
      expect(response.body).to include("ログインしてください")
    end

    describe "ログイン済み" do
      before { sign_in_as_admin(admin) }

      it "開ける" do
        get admin_daily_menus_path

        expect(response).to have_http_status(200)
        expect(selected_heading).to eq("12月30日（水） 今日")
      end

      it "date があれば、month=next が付いていても、その日を出す" do
        get admin_daily_menus_path(date: "2026-12-05", month: "next")

        expect(selected_heading).to eq("12月5日（土）")
      end

      [ "abc", "2027-02-30", "", "2027-01-05#{'a' * 200}", [ "2027-01-05" ], { "a" => "1" } ].each do |date|
        it "日付でない値（#{date.inspect.truncate(30)}）は、month=next が付いていても今日を選ぶ" do
          get admin_daily_menus_path, params: { date: date, month: "next" }

          expect(response).to have_http_status(200)
          expect(selected_heading).to eq("12月30日（水） 今日")
        end
      end
    end
  end

  describe "GET /admin/daily_menus/new" do
    def open_new(date: "2026-12-30", bento_type: "japanese")
      get new_admin_daily_menu_path, params: { date: date, bento_type: bento_type }.compact
    end

    def expect_to_be_rejected(to)
      expect(response).to redirect_to(to)
      follow_redirect!
      expect(response.body).to include("この日とタイプは登録できません")
    end

    it "未ログインならログイン画面へ移り、「ログインしてください」と出る" do
      open_new

      expect(response).to redirect_to(admin_login_path)
      follow_redirect!
      expect(response.body).to include("ログインしてください")
    end

    describe "ログイン済み" do
      before { sign_in_as_admin(admin) }

      %w[2026-12-30 2027-01-31].each do |date|
        it "#{date} の未登録のタイプは開ける" do
          open_new(date: date)

          expect(response).to have_http_status(200)
        end
      end

      %w[2026-12-29 2027-02-01 abc].each do |date|
        it "提供日が #{date} なら、その日の一覧へ移して知らせる" do
          open_new(date: date)

          expect_to_be_rejected(admin_daily_menus_path(date: date))
        end
      end

      [ nil, [ "2026-12-30" ] ].each do |date|
        it "提供日が #{date.inspect} なら、一覧へ移して知らせる" do
          open_new(date: date)

          expect_to_be_rejected(admin_daily_menus_path)
        end
      end

      [ nil, "french", [ "japanese" ] ].each do |bento_type|
        it "タイプが #{bento_type.inspect} なら、一覧へ移して知らせる" do
          open_new(bento_type: bento_type)

          expect_to_be_rejected(admin_daily_menus_path(date: "2026-12-30"))
        end
      end

      it "登録済みのタイプは、弁当が非販売でも、一覧へ移して知らせる" do
        create(:daily_menu).bento.update!(on_sale: false)

        open_new

        expect_to_be_rejected(admin_daily_menus_path(date: "2026-12-30"))
      end
    end
  end

  describe "POST /admin/daily_menus" do
    let!(:bento) { create(:bento) }

    def post_daily_menu(bento_type: "japanese", **overrides)
      daily_menu = { served_on: "2027-01-09", bento_id: bento.id, max_quantity: "30" }.merge(overrides)
      post admin_daily_menus_path, params: { bento_type: bento_type, daily_menu: daily_menu }
    end

    def expect_to_be_invalid(**overrides)
      expect { post_daily_menu(**overrides) }.not_to change(DailyMenu, :count)
      expect(response).to have_http_status(422)
    end

    def error_text(attribute)
      response.parsed_body.at_css("#daily_menu_#{attribute}_errors")&.text.to_s.squish
    end

    it "未ログインなら増やさず、ログイン画面へ移る" do
      expect { post_daily_menu }.not_to change(DailyMenu, :count)
      expect(response).to redirect_to(admin_login_path)
    end

    describe "ログイン済み" do
      before { sign_in_as_admin(admin) }

      it "正しい値なら1件増えて、送った値で保存し、その提供日の一覧へ移る" do
        expect { post_daily_menu(max_quantity: "12") }.to change(DailyMenu, :count).by(1)

        expect(DailyMenu.last).to have_attributes(served_on: Date.new(2027, 1, 9), bento: bento, max_quantity: 12)
        expect(response).to redirect_to(admin_daily_menus_path(date: "2027-01-09"))
      end

      it "誤った値なら増えず 422 で、選んだ弁当と入れた上限が残る" do
        expect_to_be_invalid(max_quantity: "1001")

        expect(response.parsed_body.at_css("option[selected]")["value"]).to eq(bento.id.to_s)
        expect(response.parsed_body.at_css("#daily_menu_max_quantity")["value"]).to eq("1001")
      end

      it "同じ弁当の重複は、弁当の欄にエラーを出す" do
        create(:daily_menu, served_on: "2027-01-09", bento: bento)

        expect_to_be_invalid

        expect(error_text(:bento)).to include("同じ提供日に同じ弁当タイプの献立がある")
      end

      it "同じタイプの別の弁当の重複も、弁当の欄にエラーを出す" do
        create(:daily_menu, served_on: "2027-01-09")

        expect_to_be_invalid

        expect(error_text(:bento)).to include("同じ提供日に同じ弁当タイプの献立がある")
      end

      it "非販売の弁当は増えず 422" do
        bento.update!(on_sale: false)

        expect_to_be_invalid
      end

      it "違うタイプの弁当でも、そのタイプが未登録なら登録する" do
        expect { post_daily_menu(bento_id: create(:bento, :western).id) }.to change(DailyMenu, :count).by(1)
      end

      it "違うタイプの弁当で、そのタイプが登録済みなら増えず 422" do
        western = create(:daily_menu, served_on: "2027-01-09", bento: create(:bento, :western)).bento

        expect_to_be_invalid(bento_id: create(:bento, :western, name: "別の#{western.name}").id)
      end

      [ "2026-12-29", "", "abc", "a" * 200 ].each do |served_on|
        it "提供日が #{served_on.truncate(20).inspect} なら 422 で、提供日の下にエラーを出す" do
          expect_to_be_invalid(served_on: served_on)

          expect(error_text(:served_on)).to start_with("提供日")
        end
      end

      [ "abc", "3000000000" ].each do |max_quantity|
        it "提供数上限が #{max_quantity} でも 500 にならず 422" do
          expect_to_be_invalid(max_quantity: max_quantity)
        end
      end

      [ "", "0", "99999999999999999999" ].each do |bento_id|
        it "弁当が #{bento_id.inspect} でも 500 にならず 422" do
          expect_to_be_invalid(bento_id: bento_id)
        end
      end

      it "タイプが4つ以外なら増やさず、送った提供日の一覧へ移して知らせる" do
        expect { post_daily_menu(bento_type: "french") }.not_to change(DailyMenu, :count)

        expect(response).to redirect_to(admin_daily_menus_path(date: "2027-01-09"))
        expect(flash[:alert]).to eq("この日とタイプは登録できません")
      end
    end
  end

  describe "編集" do
    let!(:bento) { create(:bento) }
    let!(:daily_menu) { create(:daily_menu, served_on: "2027-01-09", bento: bento) }

    def patch_daily_menu(**overrides)
      patch admin_daily_menu_path(daily_menu),
            params: { daily_menu: { bento_id: bento.id, max_quantity: "30" }.merge(overrides) }
    end

    def error_text(attribute)
      response.parsed_body.at_css("#daily_menu_#{attribute}_errors")&.text.to_s.squish
    end

    def expect_to_be_invalid(**overrides)
      expect { patch_daily_menu(**overrides) }.not_to change { daily_menu.reload.attributes }
      expect(response).to have_http_status(422)
    end

    it "未ログインなら、画面も更新もログイン画面へ移り、変わらない" do
      get edit_admin_daily_menu_path(daily_menu)
      expect(response).to redirect_to(admin_login_path)

      expect { patch_daily_menu(max_quantity: "5") }.not_to change { daily_menu.reload.max_quantity }
      expect(response).to redirect_to(admin_login_path)
    end

    describe "ログイン済み" do
      before { sign_in_as_admin(admin) }

      it "弁当と上限を更新し、その提供日の一覧へ移る" do
        other = create(:bento)

        patch_daily_menu(bento_id: other.id, max_quantity: "12")

        expect(daily_menu.reload).to have_attributes(bento: other, max_quantity: 12)
        expect(response).to redirect_to(admin_daily_menus_path(date: "2027-01-09"))
      end

      it "過ぎた日の献立も、画面を開いて更新できる" do
        travel_to Time.zone.local(2027, 1, 10, 12, 0)
        sign_in_as_admin(admin)

        get edit_admin_daily_menu_path(daily_menu)
        expect(response).to have_http_status(200)

        expect { patch_daily_menu(max_quantity: "12") }.to change { daily_menu.reload.max_quantity }.to(12)
      end

      it "提供日が送られても無視する" do
        patch_daily_menu(served_on: "2027-01-10", max_quantity: "12")

        expect(daily_menu.reload).to have_attributes(served_on: Date.new(2027, 1, 9), max_quantity: 12)
      end

      it "存在しない献立の画面と更新は 404" do
        get edit_admin_daily_menu_path(0)
        expect(response).to have_http_status(404)

        patch admin_daily_menu_path(0), params: { daily_menu: { max_quantity: "1" } }
        expect(response).to have_http_status(404)
      end

      it "非販売の弁当へは変えられず 422" do
        expect_to_be_invalid(bento_id: create(:bento, :off_sale).id)

        expect(error_text(:bento)).to eq("弁当は非販売のため選べません")
      end

      it "同じ日に登録済みの、別のタイプの弁当へは変えられず 422" do
        create(:daily_menu, served_on: "2027-01-09", bento: create(:bento, :western))

        expect_to_be_invalid(bento_id: create(:bento, :western).id)

        expect(error_text(:bento)).to eq("弁当は、同じ提供日に同じ弁当タイプの献立があるため選べません")
      end

      [ "", "0", "99999999999999999999", [ "1" ], { "a" => "1" } ].each do |bento_id|
        it "弁当が #{bento_id.inspect} なら 422 で、上限も変えない" do
          expect_to_be_invalid(bento_id: bento_id, max_quantity: "12")
        end
      end

      it "上限が配列なら 422 で、弁当も変えない" do
        expect_to_be_invalid(bento_id: create(:bento).id, max_quantity: [ "12" ])
      end

      it "選んだ弁当が選択肢になければ、別の弁当を選んだ状態にせず、選び直してもらう" do
        expect_to_be_invalid(bento_id: create(:bento, :off_sale).id)

        expect(response.parsed_body.css("option[selected]")).to be_empty
        expect(response.parsed_body.at_css("option").text).to eq("選択してください")
      end

      it "今の弁当が非販売でも、そのまま送れば上限を変えられる" do
        bento.update!(on_sale: false)

        expect { patch_daily_menu(max_quantity: "12") }.to change { daily_menu.reload.max_quantity }.to(12)
      end

      it "違うタイプの弁当でも、そのタイプが未登録なら更新する" do
        western = create(:bento, :western)

        expect { patch_daily_menu(bento_id: western.id) }.to change { daily_menu.reload.bento }.to(western)
      end

      it "上限が範囲の外なら 422 で、入れた値が残る" do
        expect_to_be_invalid(max_quantity: "1001")

        expect(response.parsed_body.at_css("#daily_menu_max_quantity")["value"]).to eq("1001")
      end

      it "上限に NUL 文字を含むと 422 で、変わらない" do
        expect_to_be_invalid(max_quantity: "12\u0000")
      end

      it "注文があれば、弁当の選択欄を出さず、上限だけを変えられる" do
        create(:order, daily_menu: daily_menu, status: "canceled")
        get edit_admin_daily_menu_path(daily_menu)
        expect(response.parsed_body.css("select")).to be_empty

        patch admin_daily_menu_path(daily_menu), params: { daily_menu: { max_quantity: "5" } }
        expect(daily_menu.reload).to have_attributes(bento: bento, max_quantity: 5)
      end

      it "注文があるのに別の弁当が送られたら 422 で、理由と保存済みの弁当を出す" do
        create(:order, daily_menu: daily_menu, status: "canceled")
        bento.update!(on_sale: false)

        expect_to_be_invalid(bento_id: create(:bento, name: "別の弁当").id)

        expect(error_text(:bento)).to eq("注文があるため変えられません")
        expect(response.body).to include("鮭の塩焼き弁当（非販売）").and(satisfy { |body| body.exclude?("別の弁当") })
      end

      # 確認がロックより前に出ると、同時に入った注文に気づかずに弁当を変えてしまう
      it "献立の行をロックしてから、注文の有無を確かめる" do
        other_id = create(:bento).id

        expect_to_lock_before_checking_orders { patch_daily_menu(bento_id: other_id) }
      end
    end
  end

  describe "DELETE /admin/daily_menus/:id" do
    let!(:daily_menu) { create(:daily_menu, served_on: "2027-01-09") }

    def delete_daily_menu
      delete admin_daily_menu_path(daily_menu)
    end

    it "未ログインなら削除せず、ログイン画面へ移る" do
      expect { delete_daily_menu }.not_to change(DailyMenu, :count)
      expect(response).to redirect_to(admin_login_path)
    end

    describe "ログイン済み" do
      before { sign_in_as_admin(admin) }

      it "注文がなければ削除して、その提供日の一覧へ移る" do
        expect { delete_daily_menu }.to change(DailyMenu, :count).by(-1)
        expect(response).to redirect_to(admin_daily_menus_path(date: "2027-01-09"))
      end

      it "もう一度送られたら 404" do
        2.times { delete_daily_menu }

        expect(response).to have_http_status(404)
      end

      it "キャンセル済みの注文だけでも削除せず、変更画面へ戻して理由を出す" do
        create(:order, daily_menu: daily_menu, status: "canceled")

        expect { delete_daily_menu }.not_to change(DailyMenu, :count)
        expect(response).to redirect_to(edit_admin_daily_menu_path(daily_menu))
        expect(flash[:alert]).to eq("注文があるため削除できません")
      end

      it "献立の行をロックしてから、注文の有無を確かめる" do
        expect_to_lock_before_checking_orders { delete_daily_menu }
      end
    end
  end
end
