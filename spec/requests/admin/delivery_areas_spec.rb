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
end
