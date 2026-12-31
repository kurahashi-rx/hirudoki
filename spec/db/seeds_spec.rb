require "rails_helper"

RSpec.describe "db/seeds.rb" do # rubocop:disable RSpec/DescribeClass -- クラスではなくシードを確かめる
  def load_seed
    Rails.application.load_seed
  end

  describe "管理者・利用者・弁当・配達エリア" do
    before { 2.times { load_seed } }

    it "2回流しても管理者は1件のまま" do
      expect(Admin.count).to eq(1)
    end

    it "2回流しても利用者は1件のまま" do
      expect(User.count).to eq(1)
    end

    it "利用者はシードのパスワードでログインできる" do
      user = User.authenticate_by(email: "user@example.com", password: "kT7#qWm2vRz9Ld")

      expect(user).to be_present
    end

    it "2回流しても弁当は5件のまま" do
      expect(Bento.count).to eq(5)
    end

    it "非販売の弁当が1件ある" do
      expect(Bento.where(on_sale: false).count).to eq(1)
    end

    it "2回流しても配達エリアは3件のまま" do
      expect(DeliveryArea.count).to eq(3)
    end

    it "無効の配達エリアが1件ある" do
      expect(DeliveryArea.where(active: false).count).to eq(1)
    end

    it "管理者はシードのパスワードでログインできる" do
      admin = Admin.authenticate_by(email: "admin@example.com", password: "pSUx1@mGpxI44F")

      expect(admin).to be_present
    end
  end

  describe "日別献立", :aggregate_failures do
    # 水曜。翌月末は 2027-01-31 で、33日分になる
    before { travel_to Time.zone.local(2026, 12, 30, 12, 0) }

    def types_on(date)
      DailyMenu.where(served_on: date).map { |menu| menu.bento.bento_type }
    end

    def reload_menus
      DailyMenu.delete_all
      load_seed
    end

    it "流した日から翌月末まで、土日も含めて毎日作る" do
      load_seed

      expect(DailyMenu.distinct.pluck(:served_on).sort).to eq((Date.new(2026, 12, 30)..Date.new(2027, 1, 31)).to_a)
      expect(DailyMenu.count).to eq(33 * 4)
    end

    it "1日に4タイプを1件ずつ、上限30で作る" do
      load_seed

      expect(types_on(Date.new(2027, 1, 3))).to match_array(%w[japanese western chinese healthy])
      expect(DailyMenu.distinct.pluck(:max_quantity)).to eq([ 30 ])
    end

    it "日本時間で日付が変わった直後に流すと、日本の日付から作る" do
      travel_to Time.zone.local(2026, 12, 31, 0, 30) # UTC では 2026-12-30

      load_seed

      expect(DailyMenu.minimum(:served_on)).to eq(Date.new(2026, 12, 31))
    end

    # シードの和食は表示順が1なので、非販売にする
    def take_seed_japanese_off_sale
      load_seed
      Bento.find_by!(name: "鮭の塩焼き弁当").update!(on_sale: false)
    end

    it "非販売の弁当は飛ばして、販売中のうち表示順が最初の弁当を使う" do
      take_seed_japanese_off_sale
      create(:bento, name: "後の弁当", position: 3)
      first = create(:bento, name: "先の弁当", position: 2)

      reload_menus

      expect(DailyMenu.of_type("japanese").find_by(served_on: Date.current).bento).to eq(first)
    end

    it "販売中の弁当がないタイプは作らず、ほかの3タイプは作る" do
      load_seed
      Bento.chinese.find_each { |bento| bento.update!(on_sale: false) }

      reload_menus

      expect(types_on(Date.current)).to match_array(%w[japanese western healthy])
      expect(DailyMenu.count).to eq(33 * 3)
    end

    it "同じ日にもう一度流しても増えない" do
      load_seed

      expect { load_seed }.not_to change(DailyMenu, :count)
    end

    it "日をおいて流すと、足りない日だけが増える" do
      load_seed
      travel_to Time.zone.local(2027, 1, 1, 12, 0)

      expect { load_seed }.to change(DailyMenu, :count).by(28 * 4) # 2月の分
    end

    describe "その日にそのタイプの献立があるとき" do
      # 別の弁当の献立（今日）と、非販売になった弁当の献立（明日）
      let!(:menus) do
        [ create(:daily_menu, bento: create(:bento, position: 10), max_quantity: 5),
          create(:daily_menu, served_on: Date.current.tomorrow, max_quantity: 7) ]
      end

      before { menus.last.bento.update!(on_sale: false) }

      it "作らない" do
        load_seed

        expect(DailyMenu.of_type("japanese").where(served_on: menus.map(&:served_on)).count).to eq(2)
      end

      it "弁当も上限も変えない" do
        expect { load_seed }.not_to(change { menus.map { |menu| menu.reload.attributes } })
      end
    end
  end
end
