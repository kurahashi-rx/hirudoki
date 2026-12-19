require "rails_helper"

RSpec.describe FactoryBot do
  it "スペックの中で create / build が使える" do
    expect(self).to respond_to(:create, :build)
  end
end
