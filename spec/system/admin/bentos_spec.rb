require "rails_helper"

RSpec.describe "管理者の弁当一覧", :aggregate_failures, type: :system do
  let(:admin) { create(:admin) }

  before do
    visit admin_login_path
    fill_in "メールアドレス", with: admin.email
    fill_in "パスワード", with: admin.password
    click_button "ログインする"
    find("[role=status]", text: "ログインしました") # ログインが終わるのを待つ
  end

  it "弁当が0件のときは文言を出す" do
    visit admin_bentos_path

    expect(page).to have_text("まだ弁当が登録されていません")
  end

  it "弁当の名前・タイプ・販売状態・価格・表示順を出す" do
    create(:bento, name: "幕の内弁当", price: 1280, position: 3)
    visit admin_bentos_path

    expect(find("li", text: "幕の内弁当"))
      .to have_text("和食").and have_text("販売中").and have_text("1,280円（税抜）").and have_text("表示順 3")
  end

  it "非販売の弁当に「非販売」のタグと点線の枠を付ける" do
    create(:bento, :off_sale, name: "酢豚弁当")

    visit admin_bentos_path

    within("li.border-dashed", text: "酢豚弁当") do
      expect(page).to have_text("非販売")
    end
  end

  it "表示順に並べる" do
    create(:bento, name: "あとの弁当", position: 2)
    create(:bento, name: "さきの弁当", position: 1)

    visit admin_bentos_path

    expect(all("li h2").map(&:text)).to eq(%w[さきの弁当 あとの弁当])
  end
end
