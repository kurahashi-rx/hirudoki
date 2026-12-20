require "rails_helper"

RSpec.describe "日本語化" do # rubocop:disable RSpec/DescribeClass -- クラスではなく設定を確かめる
  it "既定の言語が日本語になっている" do
    expect(I18n.default_locale).to eq(:ja)
  end

  it "rails-i18n の日本語訳が使える" do
    expect(I18n.t("errors.messages.blank", locale: :ja)).to eq("を入力してください")
  end
end
