class PagesController < ApplicationController
  # 画面は持たず、入口を振り分ける
  def home
    redirect_to current_user ? mypage_path : menus_path
  end
end
