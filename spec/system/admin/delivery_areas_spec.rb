require "rails_helper"

RSpec.describe "管理者の配達エリア", :aggregate_failures, type: :system do
  let(:admin) { create(:admin) }
  let(:active_label) { "有効にする（オフにすると利用者の選択肢に出ない）" }

  before { sign_in_as_admin(admin) }

  def submit_delivery_area(name: "渋谷区神南", postal_code: "150-0041")
    fill_in "エリア名", with: name
    fill_in "郵便番号", with: postal_code
    click_button "登録する"
  end

  describe "一覧" do
    it "0件のときは文言を出す" do
      visit admin_delivery_areas_path

      expect(page).to have_text("まだ配達エリアが登録されていません")
    end

    it "有効と無効の両方を、タグと郵便番号を付けて出し、無効は点線の枠にする" do
      create(:delivery_area, name: "渋谷区神南", postal_code: "1500041")
      create(:delivery_area, :inactive, name: "港区南青山", postal_code: "1070062")

      visit admin_delivery_areas_path

      expect(find("li:not(.border-dashed)", text: "渋谷区神南")).to have_text("有効").and have_text("〒150-0041")
      expect(find("li.border-dashed", text: "港区南青山")).to have_text("無効").and have_text("〒107-0062")
    end
  end

  describe "編集" do
    before do
      create(:delivery_area, :inactive, name: "渋谷区神南", postal_code: "1500041")
      visit admin_delivery_areas_path
      within("li", text: "渋谷区神南") { click_link "編集する" }
    end

    it "フォームには今の値が入っている" do
      expect(page).to have_field("エリア名", with: "渋谷区神南")
      expect(page).to have_field("郵便番号", with: "1500041")
      expect(page).to have_unchecked_field(active_label)
    end

    it "直して更新すると、一覧に反映される" do
      fill_in "エリア名", with: "渋谷区宇田川町"
      check active_label
      click_button "更新する"

      expect(page).to have_css("[role=status]", text: "配達エリアを更新しました")
      expect(find("li:not(.border-dashed)", text: "渋谷区宇田川町")).to have_text("有効")
    end

    it "誤った値で送ると、エラーを出して、打った値を残す" do
      fill_in "郵便番号", with: "150-004"
      click_button "更新する"

      expect(page).to have_css("#delivery_area_postal_code_errors", text: "郵便番号は7桁の数字で入力してください")
      expect(page).to have_field("郵便番号", with: "150-004")
    end

    it "キャンセルで一覧へ戻る" do
      click_link "キャンセル"

      expect(page).to have_current_path(admin_delivery_areas_path)
    end
  end

  describe "有効切替" do
    it "ボタン1つで無効にする" do
      create(:delivery_area, name: "渋谷区神南")
      visit admin_delivery_areas_path
      click_button "無効にする"

      expect(page).to have_css("[role=status]", text: "「渋谷区神南」を無効にしました")
      expect(page).to have_css("li.border-dashed", text: "渋谷区神南")
    end

    it "ボタン1つで有効に戻す" do
      create(:delivery_area, :inactive, name: "渋谷区神南")
      visit admin_delivery_areas_path
      click_button "有効にする"

      expect(page).to have_css("[role=status]", text: "「渋谷区神南」を有効にしました")
      expect(page).to have_css("li:not(.border-dashed)", text: "渋谷区神南")
    end
  end

  describe "削除" do
    let!(:delivery_area) { create(:delivery_area, name: "渋谷区神南") }

    it "確認のダイアログで OK すると削除する" do
      visit admin_delivery_areas_path
      accept_confirm("「渋谷区神南」を削除しますか？") { click_button "削除する" }

      expect(page).to have_css("[role=status]", text: "「渋谷区神南」を削除しました")
      expect(page).to have_no_css("li h2")
    end

    it "使われているエリアは、確認を出さずに理由を出す" do
      create(:order, delivery_area: delivery_area)
      visit admin_delivery_areas_path
      click_button "削除する"

      expect(page).to have_css("[role=alert]", text: "「渋谷区神南」は注文か定期注文で使われているため削除できません")
      expect(page).to have_css("li h2", text: "渋谷区神南")
    end
  end

  describe "登録" do
    it "一覧から登録フォームを開いて登録すると、一覧に出る" do
      visit admin_delivery_areas_path
      click_link "＋ 配達エリアを登録する"
      submit_delivery_area

      expect(page).to have_css("[role=status]", text: "配達エリアを登録しました")
      expect(find("li", text: "渋谷区神南")).to have_text("〒150-0041").and have_text("有効")
    end

    it "未入力で送ると、件数と各欄のメッセージを出す" do
      visit new_admin_delivery_area_path
      click_button "登録する"

      expect(page).to have_text("2件の入力に誤りがあります")
      expect(page).to have_css("#delivery_area_name_errors", text: "エリア名を入力してください")
      expect(page).to have_css("#delivery_area_postal_code_errors", text: "郵便番号を入力してください")
    end

    def submit_six_digits_unchecked
      visit new_admin_delivery_area_path
      uncheck active_label
      submit_delivery_area(postal_code: "１５０－００４")
    end

    it "郵便番号が6桁だと、郵便番号の形式のエラーを1件だけ出す" do
      submit_six_digits_unchecked

      expect(page).to have_text("1件の入力に誤りがあります")
      expect(page).to have_css("#delivery_area_postal_code_errors", text: "郵便番号は7桁の数字で入力してください")
    end

    it "エラーで戻ったフォームに、打った値とチェックの状態を残す" do
      submit_six_digits_unchecked

      expect(page).to have_field("エリア名", with: "渋谷区神南")
      expect(page).to have_field("郵便番号", with: "１５０－００４")
      expect(page).to have_unchecked_field(active_label)
    end

    it "エリア名と郵便番号は空、有効はチェックが入った状態で開く" do
      visit new_admin_delivery_area_path

      expect(page).to have_field("エリア名", with: "")
      expect(page).to have_field("郵便番号", with: "")
      expect(page).to have_checked_field(active_label)
    end

    it "チェックを外して登録すると「無効」で一覧に出る" do
      visit new_admin_delivery_area_path
      uncheck active_label
      submit_delivery_area

      expect(find("li", text: "渋谷区神南")).to have_text("無効")
    end

    it "キャンセルで一覧へ戻る" do
      visit new_admin_delivery_area_path
      click_link "キャンセル"

      expect(page).to have_current_path(admin_delivery_areas_path)
    end
  end
end
