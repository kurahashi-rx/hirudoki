require "rails_helper"

RSpec.describe "管理者の注文一覧", :aggregate_failures, type: :request do
  before { travel_to Time.zone.local(2027, 1, 5, 9, 0) }

  def cards
    Nokogiri::HTML5(response.body).css("main li").map { |card| card.text.squish }
  end

  def expect_admin_login_required
    expect(response).to redirect_to(admin_login_path)
    follow_redirect!
    expect(response.body).to include("ログインしてください")
  end

  it "ログインしていなければ、管理者ログインの画面へ移る（R14）" do
    get admin_orders_path

    expect_admin_login_required
  end

  it "利用者のログインでは使えない（R14）" do
    sign_in_as_user(create(:user))

    get admin_orders_path

    expect_admin_login_required
  end

  describe "ログイン済み" do
    before { sign_in_as_admin(create(:admin)) }

    def create_order_of(name, served_on:, **attributes)
      daily_menu = create(:daily_menu, served_on: served_on)
      create(:order, user: create(:user, name: name), daily_menu: daily_menu, **attributes)
    end

    it "全利用者の注文を、キャンセル済も含めて提供日の新しい順に出す（R10）" do
      create_order_of("佐藤花子", served_on: Date.new(2027, 1, 6), status: "canceled")
      create_order_of("山田太郎", served_on: Date.new(2027, 1, 7))

      get admin_orders_path

      expect(cards).to match([ include("山田太郎"), include("佐藤花子", "キャンセル済") ])
    end

    it "注文がなければ、そのことを出す（R12）" do
      get admin_orders_path

      expect(response.body).to include("まだ注文はありません")
      expect(cards).to be_empty
    end
  end
end
