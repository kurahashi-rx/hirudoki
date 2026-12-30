require "rails_helper"

RSpec.describe "管理画面のメニュー", :aggregate_failures, type: :system do
  let(:admin) { create(:admin) }

  def menu_button
    find("summary[aria-label=メニュー]")
  end

  def open_menu(path)
    visit path
    menu_button.click
  end

  describe "ログイン済み" do
    before { sign_in_as_admin(admin) }

    %i[admin_bentos_path new_admin_bento_path admin_delivery_areas_path new_admin_delivery_area_path
       admin_daily_menus_path].each do |screen|
      it "#{screen} にメニューボタンがある" do
        visit public_send(screen)

        expect(page).to have_css("summary[aria-label=メニュー]")
      end
    end

    it "画面を開いたときは閉じていて、ボタンを押すと開く" do
      visit admin_bentos_path
      expect(page).to have_no_link("配達エリア")

      menu_button.click
      expect(page).to have_link("弁当").and have_link("配達エリア").and have_link("献立")
    end

    it "開いたあと、もう一度押すと閉じる" do
      open_menu(admin_bentos_path)
      menu_button.click

      expect(page).to have_no_link("配達エリア")
    end

    it "「配達エリア」で配達エリア一覧へ移り、移った先では閉じている" do
      open_menu(admin_bentos_path)
      click_link "配達エリア"

      expect(page).to have_current_path(admin_delivery_areas_path)
      expect(page).to have_no_link("弁当", exact: true)
    end

    it "「弁当」で弁当一覧へ移る" do
      open_menu(admin_delivery_areas_path)
      click_link "弁当", exact: true

      expect(page).to have_current_path(admin_bentos_path)
    end

    %i[admin_bentos_path admin_delivery_areas_path].each do |screen|
      it "#{screen} の「献立」で献立の一覧へ移る" do
        open_menu(public_send(screen))
        click_link "献立"

        expect(page).to have_current_path(admin_daily_menus_path)
      end
    end

    it "献立の一覧では「献立」だけに aria-current=page が付く" do
      open_menu(admin_daily_menus_path)

      expect(page).to have_css("nav a[aria-current='page']", exact_text: "献立")
      expect(page).to have_css("nav a[aria-current]", count: 1)
    end

    it "献立の登録の画面にもメニューがあり、「献立」だけに aria-current=true が付く" do
      open_menu(new_admin_daily_menu_path(date: Date.current, bento_type: "japanese"))

      expect(page).to have_css("nav a[aria-current='true']", exact_text: "献立")
      expect(page).to have_css("nav a[aria-current]", count: 1)
    end

    { admin_bentos_path: %w[弁当 配達エリア page], new_admin_bento_path: %w[弁当 配達エリア true],
      admin_delivery_areas_path: %w[配達エリア 弁当 page],
      new_admin_delivery_area_path: %w[配達エリア 弁当 true] }.each do |screen, (current, other, value)|
      it "#{screen} では「#{current}」だけに aria-current=#{value} が付く" do
        open_menu(public_send(screen))

        expect(page).to have_css("nav a[aria-current='#{value}']", exact_text: current)
        expect(page).to have_css("nav a:not([aria-current])", exact_text: other)
      end
    end

    def go_to_delivery_areas_and_back
      open_menu(admin_bentos_path)
      click_link "配達エリア"
      find("h1", text: "配達エリア一覧")
      page.go_back
    end

    it "メニューから移ったあと「戻る」で戻っても、閉じている" do
      go_to_delivery_areas_and_back

      expect(page).to have_css("h1", text: "弁当一覧")
      expect(page).to have_no_link("配達エリア")
    end
  end

  it "ログイン画面には出ない" do
    visit admin_login_path

    expect(page).to have_button("ログインする")
    expect(page).to have_no_css("summary")
  end
end
