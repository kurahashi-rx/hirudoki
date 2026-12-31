require "rails_helper"

RSpec.describe "管理者の弁当一覧", :aggregate_failures, type: :system do
  let(:admin) { create(:admin) }

  before { sign_in_as_admin(admin) }

  it "弁当が0件のときは文言を出す" do
    visit admin_bentos_path

    expect(page).to have_text("まだ弁当が登録されていません")
  end

  it "弁当の名前・タイプ・販売状態・価格・表示順を出す" do
    create(:bento, name: "幕の内弁当", price: 1280, position: 3)
    visit admin_bentos_path

    expect(find("li", text: "幕の内弁当"))
      .to have_text("和食").and have_text("販売中").and have_text("1,280円（税抜）").and have_text("表示順 3")
  end

  it "非販売の弁当に「非販売」のタグと点線の枠を付ける" do
    create(:bento, :off_sale, name: "酢豚弁当")

    visit admin_bentos_path

    within("li.border-dashed", text: "酢豚弁当") do
      expect(page).to have_text("非販売")
    end
  end

  it "表示順に並べる" do
    create(:bento, name: "あとの弁当", position: 2)
    create(:bento, name: "さきの弁当", position: 1)

    visit admin_bentos_path

    expect(all("li h2").map(&:text)).to eq(%w[さきの弁当 あとの弁当])
  end

  describe "登録" do
    def fill_in_bento(name: "唐揚げ弁当", price: "700")
      fill_in "弁当名", with: name
      choose "洋食"
      fill_in "価格（税抜・1個あたり）", with: price
    end

    def fill_in_and_submit(**attributes)
      fill_in_bento(**attributes)
      click_button "登録する"
    end

    def submit_bento(**attributes)
      visit new_admin_bento_path
      fill_in_and_submit(**attributes)
    end

    def submit_without_required_fields
      visit new_admin_bento_path
      fill_in "説明", with: "残る説明"
      fill_in "表示順", with: ""
      uncheck "販売する（オフにすると利用者に表示されない）"
      click_button "登録する"
    end

    it "一覧から登録フォームを開いて登録すると、一覧に出る" do
      visit admin_bentos_path
      click_link "＋ 弁当を登録する"
      fill_in_and_submit

      expect(page).to have_css("[role=status]", text: "弁当を登録しました")
      expect(find("li", text: "唐揚げ弁当")).to have_text("洋食").and have_text("700円").and have_text("販売中")
    end

    it "未登録の項目があると、件数と各項目のメッセージを出し、入力した値を残す" do
      submit_without_required_fields

      expect(page).to have_text("4件の入力に誤りがあります")
      { name: "弁当名", bento_type: "弁当タイプ", price: "価格", position: "表示順" }.each do |attribute, label|
        expect(page).to have_css("#bento_#{attribute}_errors", text: "#{label}を入力してください")
      end
    end

    it "エラーで戻ったフォームに、説明とチェックの状態を残す" do
      submit_without_required_fields

      expect(page).to have_field("説明", with: "残る説明")
      expect(page).to have_unchecked_field("販売する（オフにすると利用者に表示されない）")
    end

    it "数値でない価格も、入力したまま残す" do
      submit_bento(price: "abc")

      expect(page).to have_css("#bento_price_errors")
      expect(page).to have_field("弁当名", with: "唐揚げ弁当")
      expect(page).to have_checked_field("洋食")
      expect(page).to have_field("価格（税抜・1個あたり）", with: "abc")
    end

    it "表示順の初期値は件数＋1で、タイプは未選択、販売するはオン" do
      create_list(:bento, 2)

      visit new_admin_bento_path

      expect(page).to have_field("表示順", with: "3")
      expect(page).to have_no_checked_field("bento[bento_type]")
      expect(page).to have_checked_field("販売する（オフにすると利用者に表示されない）")
    end

    it "キャンセルで一覧へ戻る" do
      visit new_admin_bento_path
      click_link "キャンセル"

      expect(page).to have_current_path(admin_bentos_path)
    end

    %w[0 100000].each do |price|
      it "価格 #{price} は登録できる" do
        submit_bento(price: price)

        expect(page).to have_css("[role=status]", text: "弁当を登録しました")
      end
    end

    %w[-1 100001].each do |price|
      it "価格 #{price} は弾かれる" do
        submit_bento(price: price)

        expect(page).to have_text("1件の入力に誤りがあります")
        expect(page).to have_css("#bento_price_errors")
      end
    end
  end

  describe "詳細と編集" do
    let!(:bento) do
      create(:bento, name: "鮭の塩焼き弁当", description: "焼き鮭。\nだし巻き卵。", price: 1280, position: 3)
    end

    # 見出しのすぐ後ろの値
    def detail(term)
      find(:xpath, "//dt[normalize-space()='#{term}']/following-sibling::dd[1]")
    end

    it "一覧のカードから詳細へ移り、一覧へ戻れる" do
      visit admin_bentos_path
      click_link "鮭の塩焼き弁当"
      expect(page).to have_current_path(admin_bento_path(bento))

      click_link "弁当一覧へ戻る"
      expect(page).to have_current_path(admin_bentos_path)
    end

    it "詳細に内容を出す" do
      visit admin_bento_path(bento)

      expect(page).to have_text("和食").and have_text("1,280円（税抜）").and have_text("販売中")
      expect(detail("表示順")).to have_text("3")
      # 改行を保つ
      expect(detail("説明").text).to eq("焼き鮭。\nだし巻き卵。")
    end

    it "説明が空なら「なし」と出す" do
      bento.update!(description: "")

      visit admin_bento_path(bento)

      expect(detail("説明")).to have_text("なし")
    end

    def rename_from_detail(name)
      visit admin_bento_path(bento)
      click_link "編集する"
      fill_in "弁当名", with: name
      click_button "更新する"
    end

    it "編集して更新すると、詳細に戻って知らせる" do
      rename_from_detail("焼き鮭弁当")

      expect(page).to have_css("[role=status]", text: "弁当を更新しました")
      expect(page).to have_current_path(admin_bento_path(bento))
      expect(page).to have_text("焼き鮭弁当")
    end

    it "編集のキャンセルは詳細へ戻る" do
      visit edit_admin_bento_path(bento)
      click_link "キャンセル"

      expect(page).to have_current_path(admin_bento_path(bento))
    end
  end

  describe "販売切替と削除" do
    let!(:bento) { create(:bento, name: "油淋鶏弁当") }

    before { visit admin_bento_path(bento) }

    it "ボタン1つで非販売にして、再開できる" do
      click_button "非販売にする"
      expect(page).to have_css("[role=status]", text: "非販売にしました")

      click_button "販売を再開する"
      expect(page).to have_css("[role=status]", text: "販売を再開しました")
    end

    it "確認のダイアログで OK すると削除する" do
      accept_confirm { click_button "削除する" }

      expect(page).to have_css("[role=status]", text: "「油淋鶏弁当」を削除しました")
      expect(page).to have_current_path(admin_bentos_path)
    end

    it "使われている弁当は、確認を出さずに理由を出す" do
      create(:daily_menu, bento: bento)
      visit admin_bento_path(bento)

      click_button "削除する"

      expect(page).to have_css("[role=alert]", text: "献立か注文で使われているため削除できません")
    end
  end

  describe "画像" do
    def register_with_image(path)
      visit new_admin_bento_path
      fill_in "弁当名", with: "唐揚げ弁当"
      choose "洋食"
      fill_in "価格（税抜・1個あたり）", with: "700"
      attach_file "画像（1枚）", path
      click_button "登録する"
    end

    # 縮小版が実際に作られて表示できたときの、画像の幅
    def natural_width(image)
      image.evaluate_async_script("const done = arguments[0]; this.decode().then(() => done(this.naturalWidth))")
    end

    it "登録した画像を、一覧に正方形の縮小版で出す" do
      register_with_image(image_path)

      expect(natural_width(find("li", text: "唐揚げ弁当").find("img"))).to eq(176)
    end

    it "詳細と編集にも出す" do
      bento = create(:bento, image: upload(image_path))

      [ admin_bento_path(bento), edit_admin_bento_path(bento) ].each do |path|
        visit path

        expect(natural_width(find("main img"))).to eq(400)
      end
    end

    it "弾く画像は、画像の欄に理由を出す" do
      register_with_image(image_path("bento.gif"))

      expect(page).to have_css("#bento_image_errors", text: "JPEG・PNG・WebP")
    end

    it "利用者の献立一覧にも出す" do
      bento = create(:bento, image: upload(image_path))
      create(:daily_menu, bento: bento, served_on: Date.current.next_day)

      visit menus_path(date: Date.current.next_day)

      expect(natural_width(find("li", text: bento.name).find("img"))).to eq(176)
    end
  end

  describe "絞り込み" do
    before do
      create(:bento, name: "鮭の弁当")
      create(:bento, :chinese, name: "酢豚の弁当")
      visit admin_bentos_path
    end

    it "チップを押すとそのタイプだけになり、「すべて」で戻る" do
      click_link "中華"
      expect(page).to have_css("a[aria-current]", text: "中華").and have_no_text("鮭の弁当")

      click_link "すべて"
      expect(page).to have_text("鮭の弁当").and have_text("酢豚の弁当")
    end
  end
end
