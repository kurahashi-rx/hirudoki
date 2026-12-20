require "rails_helper"

RSpec.describe "has_secure_password" do # rubocop:disable RSpec/DescribeClass -- クラスではなく設定を確かめる
  it "使う bcrypt が読み込まれている" do
    expect(defined?(BCrypt::Password)).to eq("constant")
  end
end
