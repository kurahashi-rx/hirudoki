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
      before { post admin_login_path, params: { email: admin.email, password: admin.password } }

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
end
