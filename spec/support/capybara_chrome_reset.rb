# Capybara 3.40.0 と Chrome 158 以降の組み合わせで、システムスペックが失敗する問題の回避策。
#
# Capybara はテストのたびにブラウザの状態をリセットする。その際、CDP（Chrome を外から操作する仕組み）の
# Storage.clearDataForOrigin に origin "*"（全サイト）を渡すが、Chrome 158 以降は "*" を不正な URL として拒否する。
# リセットが失敗すると Cookie が消えず、次のテストがログインしたまま始まってしまう。
#
# ここでは "*" の代わりに、Cookie は Network.clearBrowserCookies で、それ以外の保存領域は
# テスト用サーバーの origin を指定して消す。
# 参考：https://github.com/teamcapybara/capybara/issues/2865
# Capybara の修正版が出たら、このファイルは消す。
require "capybara/selenium/driver"
require "capybara/selenium/driver_specializations/chrome_driver"

module ClearStorageWithoutWildcardOrigin
  def execute_cdp(cmd, params = {})
    return super unless cmd == "Storage.clearDataForOrigin" && params[:origin] == "*"

    types = params[:storageTypes].to_s.split(",")
    super("Network.clearBrowserCookies") if types.delete("cookies")

    origin = Capybara.current_session.server&.base_url
    super(cmd, params.merge(origin: origin, storageTypes: types.join(","))) if origin && types.any?
  end
end

Capybara::Selenium::Driver::ChromeDriver.prepend(ClearStorageWithoutWildcardOrigin)
