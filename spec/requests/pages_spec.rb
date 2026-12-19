require "rails_helper"

RSpec.describe "Pages", type: :request do
  describe "GET /" do
    it "サイト名を表示する", :aggregate_failures do
      get root_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("ひるどき")
    end
  end
end
