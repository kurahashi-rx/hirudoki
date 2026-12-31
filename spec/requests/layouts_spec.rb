require "rails_helper"

RSpec.describe "画面の言語", type: :request do
  def page_lang
    response.parsed_body.at_css("html")["lang"]
  end

  it "利用者側のレイアウトは日本語と示す" do
    get menus_path

    expect(page_lang).to eq("ja")
  end

  it "管理者のログイン画面のレイアウトは日本語と示す" do
    get admin_login_path

    expect(page_lang).to eq("ja")
  end

  it "管理画面のレイアウトは日本語と示す" do
    sign_in_as_admin(create(:admin))
    get admin_bentos_path

    expect(page_lang).to eq("ja")
  end
end
