# システムスペック（type: :system）は、画面を出さない Chrome で動かす
# 手元（WSL）では setup.sh が入れた Chrome、CI では ubuntu-latest に入っている Chrome を使う
RSpec.configure do |config|
  config.before(:each, type: :system) do
    driven_by :selenium, using: :headless_chrome, screen_size: [ 1400, 1400 ]
  end
end
