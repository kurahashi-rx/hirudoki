require "rails_helper"

RSpec.describe "トップページ", type: :system do
  it "見出しを表示する" do
    visit root_path

    expect(page).to have_css("h1", text: "ひるどき")
  end
end
