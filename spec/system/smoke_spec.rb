require "rails_helper"

# ブラウザ（Chrome）・Capybara・アプリの起動がつながっているかだけを確かめる。
# 画面がまだないので、Rails 標準のヘルスチェック /up を開く（起動できていれば背景が緑の空ページ）。
# ドメイン基盤ライン（Skeleton）で一本道のシステムスペックができたら、このファイルは消してよい。
RSpec.describe "Smoke", type: :system do
  it "ブラウザでアプリを開ける" do
    visit "/up"
    expect(page).to have_css("body[style*='green']")
  end
end
