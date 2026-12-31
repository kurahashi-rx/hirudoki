require "rails_helper"

RSpec.describe "献立一覧", :aggregate_failures, type: :request do
  before { travel_to Time.zone.local(2027, 1, 5, 9, 0) }

  def shown_date
    Nokogiri::HTML5(response.body).at("main h2").text.strip
  end

  it "ログインしていなくても見られる" do
    get menus_path

    expect(response).to have_http_status(:ok)
  end

  it "10:00ちょうどは、今日を最初に選ぶ" do
    travel_to Time.zone.local(2027, 1, 5, 10, 0, 0)

    get menus_path

    expect(shown_date).to start_with("1月5日（火）の献立")
  end

  it "10:00を過ぎたら、明日を最初に選ぶ" do
    travel_to Time.zone.local(2027, 1, 5, 10, 0, 1)

    get menus_path

    expect(shown_date).to start_with("1月6日（水）の献立")
  end

  it "14日先は選べる" do
    get menus_path(date: "2027-01-19")

    expect(shown_date).to start_with("1月19日（火）の献立")
  end

  it "前日、15日先、日付でない値は、最初の日にする" do
    [ "2027-01-04", "2027-01-20", "abc", "2027-02-30", [ "2027-01-06" ], { a: "1" } ].each do |date|
      get menus_path(date: date)

      expect(shown_date).to start_with("1月5日（火）の献立"), date.inspect
    end
  end

  it "4タイプ以外の値は「すべて」にする" do
    create(:daily_menu)

    [ "abc", [ "western" ] ].each do |type|
      get menus_path(type: type)

      expect(response.body).to include("鮭の塩焼き弁当"), type.inspect
    end
  end
end
