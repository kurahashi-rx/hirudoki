require "rails_helper"

RSpec.describe "タイムゾーン" do # rubocop:disable RSpec/DescribeClass -- クラスではなく設定を確かめる
  it "日本時間になっている" do
    expect(Time.zone.name).to eq("Asia/Tokyo")
  end
end
