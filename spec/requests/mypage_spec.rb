require "rails_helper"

RSpec.describe "マイページ", :aggregate_failures, type: :request do
  def expect_login_required
    expect(response).to redirect_to(login_path)
    follow_redirect!
    expect(response.body).to include("ログインしてください")
  end

  it "ログインしていなければ、ログイン画面へ移る" do
    get mypage_path

    expect_login_required
  end

  it "管理者のログインでは使えない" do
    sign_in_as_admin(create(:admin))

    get mypage_path

    expect_login_required
  end

  it "ログイン中に利用者のレコードが消えたら、未ログインとして扱う" do
    user = create(:user)
    sign_in_as_user(user)
    user.destroy!

    get mypage_path

    expect_login_required
  end

  describe "注文履歴" do
    let(:user) { create(:user) }

    before do
      travel_to Time.zone.local(2027, 1, 5, 9, 0)
      sign_in_as_user(user)
    end

    def cards
      Nokogiri::HTML5(response.body).css("main li").map { |card| card.text.squish }
    end

    it "自分の注文は出し、ほかの利用者の注文は出さない（R1）" do
      daily_menu = create(:daily_menu)
      create(:order, user: user, daily_menu: daily_menu, quantity: 1)
      create(:order, daily_menu: daily_menu, quantity: 2)

      get mypage_path

      expect(cards).to contain_exactly(include("1個"))
    end

    it "提供日の新しい順に出す（R3）" do
      # 作った順（古い順も新しい順も）と取り違えないように、まぜた順で作る
      [ 6, 8, 7 ].each do |day|
        create(:order, user: user, daily_menu: create(:daily_menu, served_on: Date.new(2027, 1, day)))
      end

      get mypage_path

      expect(cards).to match([ include("1月8日"), include("1月7日"), include("1月6日") ])
    end

    it "キャンセル済も出す（R2）" do
      create(:order, user: user, status: "canceled")

      get mypage_path

      expect(cards).to contain_exactly(include("キャンセル済"))
    end

    it "注文がなければ、そのことを出す（R5）" do
      get mypage_path

      expect(response.body).to include("まだ注文はありません")
      expect(cards).to be_empty
    end
  end
end
