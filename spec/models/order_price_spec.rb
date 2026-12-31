require "rails_helper"

RSpec.describe OrderPrice, :aggregate_failures do
  def price(unit_price: 680, quantity: 1, unit_discount: 0)
    described_class.new(unit_price: unit_price, quantity: quantity, unit_discount: unit_discount)
  end

  it "小計の8%を消費税にして、合計に足す" do
    expect(price).to have_attributes(subtotal: 680, tax: 54, total: 734)
  end

  it "消費税の1円未満は切り捨てる" do
    expect(price(quantity: 3)).to have_attributes(subtotal: 2040, tax: 163, total: 2203)
  end

  it "割引単価を引いてから個数を掛ける" do
    expect(price(quantity: 2, unit_discount: 50)).to have_attributes(subtotal: 1260, tax: 100, total: 1360)
  end

  it "割引で単価が0未満になるときは0円にする" do
    expect(price(unit_price: 30, quantity: 2, unit_discount: 50)).to have_attributes(subtotal: 0, tax: 0, total: 0)
  end
end
