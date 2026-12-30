require "rails_helper"

RSpec.describe "管理者の日別献立", :aggregate_failures, type: :request do
  let(:admin) { create(:admin) }

  # 水曜。翌月は年をまたいで 2027年1月になる
  before { travel_to Time.zone.local(2026, 12, 30, 12, 0) }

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
end
