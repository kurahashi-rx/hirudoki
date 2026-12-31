require "rails_helper"

RSpec.describe "Pages", type: :request do
  describe "GET /" do
    it "ログインしていなければ、献立一覧へ移る" do
      get root_path

      expect(response).to redirect_to(menus_path)
    end

    it "ログイン中は、マイページへ移る" do
      sign_in_as_user(create(:user))

      get root_path

      expect(response).to redirect_to(mypage_path)
    end
  end
end
