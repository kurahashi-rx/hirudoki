# テストの中で FactoryBot.create(:xxx) を create(:xxx) と短く書けるようにする
RSpec.configure do |config|
  config.include FactoryBot::Syntax::Methods
end
