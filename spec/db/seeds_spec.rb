require "rails_helper"

RSpec.describe "db/seeds.rb" do # rubocop:disable RSpec/DescribeClass -- クラスではなくシードを確かめる
  before { 2.times { Rails.application.load_seed } }

  it "2回流しても管理者は1件のまま" do
    expect(Admin.count).to eq(1)
  end

  it "2回流しても弁当は5件のまま" do
    expect(Bento.count).to eq(5)
  end

  it "非販売の弁当が1件ある" do
    expect(Bento.where(on_sale: false).count).to eq(1)
  end

  it "2回流しても配達エリアは3件のまま" do
    expect(DeliveryArea.count).to eq(3)
  end

  it "無効の配達エリアが1件ある" do
    expect(DeliveryArea.where(active: false).count).to eq(1)
  end

  it "管理者はシードのパスワードでログインできる" do
    admin = Admin.authenticate_by(email: "admin@example.com", password: "pSUx1@mGpxI44F")

    expect(admin).to be_present
  end
end
