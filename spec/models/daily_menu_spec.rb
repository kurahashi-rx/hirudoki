require "rails_helper"

RSpec.describe DailyMenu, :aggregate_failures do
  # 水曜。翌月は年をまたいで 2027年1月になる
  before { travel_to Time.zone.local(2026, 12, 30, 12, 0) }

  def errors_on(daily_menu, attribute)
    daily_menu.validate
    daily_menu.errors.where(attribute).map(&:type)
  end

  it "ファクトリーの内容で保存できる" do
    expect(create(:daily_menu)).to be_persisted
  end

  describe "提供日" do
    { "当日" => "2026-12-30", "翌月の末日" => "2027-01-31",
      "土曜" => "2027-01-02", "日曜" => "2027-01-03" }.each do |label, date|
      it "#{label}は有効" do
        expect(build(:daily_menu, served_on: date)).to be_valid
      end
    end

    { "前日" => "2026-12-29", "翌々月の1日" => "2027-02-01" }.each do |label, date|
      it "#{label}は無効" do
        daily_menu = build(:daily_menu, served_on: date)

        expect(errors_on(daily_menu, :served_on)).to eq([ :not_registrable ])
        expect(daily_menu.errors.full_messages).to eq([ "提供日は今日から翌月末までの日付にしてください" ])
      end
    end

    [ "", "abc", "2027-02-30" ].each do |date|
      it "#{date.inspect} は「入力してください」の1件だけ" do
        expect(errors_on(build(:daily_menu, served_on: date), :served_on)).to eq([ :blank ])
      end
    end

    it "範囲は日本時間の今日で決まる" do
      travel_to Time.zone.local(2027, 1, 1, 0, 30) # UTC では 2026-12-31

      expect(build(:daily_menu, served_on: "2027-01-01")).to be_valid
      expect(errors_on(build(:daily_menu, served_on: "2026-12-31"), :served_on)).to eq([ :not_registrable ])
    end

    it "今日が月末でも、翌月末まで有効" do
      travel_to Time.zone.local(2027, 1, 31, 12, 0)

      expect(build(:daily_menu, served_on: "2027-02-28")).to be_valid
      expect(build(:daily_menu, served_on: "2027-03-01")).not_to be_valid
    end

    it "10:00 を過ぎた当日も有効" do
      travel_to Time.zone.local(2026, 12, 30, 23, 59)

      expect(build(:daily_menu, served_on: "2026-12-30")).to be_valid
    end
  end

  describe "弁当" do
    it "販売中の弁当は有効" do
      expect(build(:daily_menu, bento: create(:bento))).to be_valid
    end

    it "未選択は1件だけのエラー" do
      daily_menu = build(:daily_menu, bento: nil)

      daily_menu.validate
      expect(daily_menu.errors.full_messages).to eq([ "弁当を入力してください" ])
    end

    it "存在しない弁当は1件だけのエラー" do
      daily_menu = build(:daily_menu, bento: nil, bento_id: 0)

      daily_menu.validate
      expect(daily_menu.errors.full_messages).to eq([ "弁当を入力してください" ])
    end

    it "非販売の弁当は無効" do
      daily_menu = build(:daily_menu, bento: create(:bento, :off_sale))

      expect(errors_on(daily_menu, :bento)).to eq([ :off_sale ])
      expect(daily_menu.errors.full_messages).to eq([ "弁当は非販売のため選べません" ])
    end

    it "登録済みと同じタイプの非販売の弁当でも、エラーは1件だけ" do
      create(:daily_menu)

      expect(errors_on(build(:daily_menu, bento: create(:bento, :off_sale)), :bento)).to eq([ :off_sale ])
    end
  end

  describe "提供数上限" do
    [ 0, 1000 ].each do |quantity|
      it "#{quantity} は有効" do
        expect(build(:daily_menu, max_quantity: quantity)).to be_valid
      end
    end

    [ -1, 1001, 1.5, "abc", "３０", 3_000_000_000 ].each do |quantity|
      it "#{quantity.inspect} は無効" do
        daily_menu = build(:daily_menu, max_quantity: quantity)

        daily_menu.validate
        expect(daily_menu.errors).to include(:max_quantity)
      end
    end

    it "空は「入力してください」の1件だけ" do
      expect(errors_on(build(:daily_menu, max_quantity: ""), :max_quantity)).to eq([ :blank ])
    end
  end

  describe "同じ提供日・同じ弁当タイプ" do
    let!(:registered) { create(:daily_menu) }

    it "同じ提供日でも違うタイプなら登録でき、4タイプそろう" do
      %i[western chinese healthy].each { |type| create(:daily_menu, bento: create(:bento, type)) }

      expect(described_class.where(served_on: Date.current).count).to eq(4)
    end

    it "同じタイプでも違う提供日なら登録できる" do
      expect(build(:daily_menu, served_on: Date.current.tomorrow)).to be_valid
    end

    it "同じタイプの別の弁当は、弁当の欄のエラー1件で無効" do
      daily_menu = build(:daily_menu)

      expect(errors_on(daily_menu, :bento)).to eq([ :same_type_taken ])
      expect(daily_menu.errors.full_messages)
        .to eq([ "弁当は、同じ提供日に同じ弁当タイプの献立があるため登録できません" ])
    end

    it "同じ弁当をもう一度でも、エラーは1件だけ" do
      daily_menu = build(:daily_menu, bento: registered.bento)

      daily_menu.validate
      expect(daily_menu.errors.map(&:type)).to eq([ :same_type_taken ])
    end

    it "登録済みの弁当が非販売になっていても無効" do
      registered.bento.update!(on_sale: false)

      expect(errors_on(build(:daily_menu), :bento)).to eq([ :same_type_taken ])
    end
  end

  describe "登録したあと" do
    let!(:daily_menu) { create(:daily_menu) }

    it "弁当が非販売になっても有効で、保存し直せる" do
      daily_menu.bento.update!(on_sale: false)

      expect(daily_menu.reload.update(max_quantity: 10)).to be(true)
    end

    it "提供日を過ぎても有効で、保存し直せる" do
      travel_to 1.day.from_now

      expect(daily_menu.reload.update(max_quantity: 10)).to be(true)
    end
  end

  describe ".registrable_dates" do
    it "今日から翌月末まで" do
      expect(described_class.registrable_dates).to eq(Date.new(2026, 12, 30)..Date.new(2027, 1, 31))
    end
  end

  describe ".of_type" do
    it "弁当タイプで絞る" do
      japanese = create(:daily_menu)
      create(:daily_menu, bento: create(:bento, :western))

      expect(described_class.of_type("japanese")).to contain_exactly(japanese)
    end
  end

  describe "DB の制約" do
    it "検証を飛ばしても、同じ提供日・同じ弁当は2件保存できない" do
      daily_menu = create(:daily_menu)

      expect { daily_menu.dup.save!(validate: false) }.to raise_error(ActiveRecord::RecordNotUnique)
    end

    it "検証を飛ばしても、負の提供数上限は保存できない" do
      daily_menu = create(:daily_menu)

      expect { daily_menu.update_column(:max_quantity, -1) }
        .to raise_error(ActiveRecord::StatementInvalid, /daily_menus_max_quantity_non_negative/)
    end
  end
end
