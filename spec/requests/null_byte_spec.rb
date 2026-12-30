require "rails_helper"

# 画面の操作では入らない NUL 文字は、PostgreSQL や bcrypt に渡ると例外（500）になる
RSpec.describe "NUL 文字を含む値の送信", :aggregate_failures, type: :request do
  let(:admin) { create(:admin) }

  describe "ログイン" do
    %i[email password].each do |field|
      it "#{field} に含まれていると 422 で、ログインしない" do
        params = { email: admin.email, password: admin.password }
        post admin_login_path, params: params.merge(field => "#{params[field]}\u0000")

        expect(response).to have_http_status(422)
        expect(session[:admin_id]).to be_nil
      end
    end
  end

  describe "弁当の登録" do
    let(:valid_params) do
      { name: "唐揚げ弁当", description: "鶏の唐揚げ", bento_type: "japanese", price: "700", position: "1", on_sale: "1" }
    end

    before { sign_in_as_admin(admin) }

    %i[name description bento_type price position on_sale].each do |field|
      it "#{field} に含まれていると 422 で、増えない" do
        params = valid_params.merge(field => "#{valid_params[field]}\u0000")

        expect { post admin_bentos_path, params: { bento: params } }.not_to change(Bento, :count)
        expect(response).to have_http_status(422)
      end
    end
  end

  describe "配達エリアの登録" do
    let(:valid_params) { { name: "渋谷区神南", postal_code: "1500041", active: "1" } }

    before { sign_in_as_admin(admin) }

    %i[name postal_code active].each do |field|
      it "#{field} に含まれていると 422 で、増えない" do
        params = valid_params.merge(field => "#{valid_params[field]}\u0000")

        expect { post admin_delivery_areas_path, params: { delivery_area: params } }
          .not_to change(DeliveryArea, :count)
        expect(response).to have_http_status(422)
      end
    end
  end

  it "配列の中に含まれていても 422" do
    post admin_login_path, params: { email: [ "a\u0000" ], password: "password123" }

    expect(response).to have_http_status(422)
  end

  describe "日別献立の登録" do
    let(:bento) { create(:bento) }
    let(:valid_params) { { served_on: Date.current.to_s, bento_id: bento.id.to_s, max_quantity: "30" } }

    before { sign_in_as_admin(admin) }

    %i[served_on bento_id max_quantity].each do |field|
      it "#{field} に含まれていると 422 で、増えない" do
        params = { bento_type: "japanese", daily_menu: valid_params.merge(field => "#{valid_params[field]}\u0000") }

        expect { post admin_daily_menus_path, params: params }.not_to change(DailyMenu, :count)
        expect(response).to have_http_status(422)
      end
    end

    it "bento_type に含まれていると 422 で、増えない" do
      params = { bento_type: "japanese\u0000", daily_menu: valid_params }

      expect { post admin_daily_menus_path, params: params }.not_to change(DailyMenu, :count)
      expect(response).to have_http_status(422)
    end
  end
end
