require "rails_helper"

RSpec.describe DailyMenuCalendar, :aggregate_failures do
  # 水曜。翌月は年をまたいで 2027年1月になる
  before { travel_to Time.zone.local(2026, 12, 30, 12, 0) }

  let(:today) { Date.new(2026, 12, 30) }
  let(:types) { %w[japanese western chinese healthy] }
  let(:bentos) { types.index_with { |type| create(:bento, bento_type: type) } }
  let(:off_sale_bento) { create(:bento, :off_sale) }

  def register(date, only: types)
    only.map { |type| create(:daily_menu, served_on: date, bento: bentos[type]) }
  end

  # 過ぎた日や非販売の弁当の献立は、登録の検証を通らないので、あとから状態を変える
  def register_past(date, only: types)
    travel_to(date.in_time_zone) { register(date, only: only) }
  end

  def register_off_sale(date, only: types)
    register(date, only: only).first.bento.update!(on_sale: false)
  end

  describe "出す月" do
    it "何も指定しなければ、今月の1日から末日まで" do
      expect(described_class.new.dates).to eq((Date.new(2026, 12, 1)..Date.new(2026, 12, 31)).to_a)
    end

    it "翌月の指定があれば、翌月の1日から末日まで" do
      expect(described_class.new(next_month: true).dates)
        .to eq((Date.new(2027, 1, 1)..Date.new(2027, 1, 31)).to_a)
    end
  end

  describe "日の指定" do
    [ Date.new(2026, 12, 1), Date.new(2027, 1, 31) ].each do |date|
      it "#{date} は、その日を選んで、その月を出す" do
        calendar = described_class.new(date: date)

        expect(calendar.selected_date).to eq(date)
        expect(calendar.dates).to include(date)
      end
    end

    [ Date.new(2026, 11, 30), Date.new(2027, 2, 1) ].each do |date|
      it "#{date} は、今日を選んで今月を出す" do
        calendar = described_class.new(date: date, next_month: true)

        expect(calendar.selected_date).to eq(today)
        expect(calendar.dates.first).to eq(Date.new(2026, 12, 1))
      end
    end
  end

  describe "最初に選ぶ日" do
    it "今月は、今日の献立がそろっていて、先に確認が必要な日があっても、今日" do
      register(today)

      expect(described_class.new.selected_date).to eq(today)
    end

    it "翌月は、確認が必要な最初の日" do
      register(Date.new(2027, 1, 1))

      expect(described_class.new(next_month: true).selected_date).to eq(Date.new(2027, 1, 2))
    end

    it "翌月に確認が必要な日がなければ、1日" do
      (Date.new(2027, 1, 1)..Date.new(2027, 1, 31)).each { |date| register(date) }

      calendar = described_class.new(next_month: true)

      expect(calendar.attention_count).to eq(0)
      expect(calendar.selected_date).to eq(Date.new(2027, 1, 1))
    end
  end

  describe "確認が必要な日の印" do
    it "1タイプでも未登録なら「未登録」。今日と土日も対象" do
      register(today, only: types.first(3))

      expect(described_class.new.marks(today)).to eq([ :unregistered ])
      expect(described_class.new(next_month: true).marks(Date.new(2027, 1, 3))).to eq([ :unregistered ])
    end

    it "非販売の弁当の献立があれば「非販売」" do
      register_off_sale(today)

      expect(described_class.new.marks(today)).to eq([ :off_sale ])
    end

    it "未登録と非販売の両方なら、両方" do
      register_off_sale(today, only: types.first(3))

      expect(described_class.new.marks(today)).to eq(%i[unregistered off_sale])
    end

    it "4タイプとも販売中の弁当でそろった日には付かない" do
      register(today)

      expect(described_class.new.marks(today)).to eq([])
    end

    it "過ぎた日には、未登録でも非販売でも付かない" do
      register_past(today.yesterday, only: types.first(3))
      bentos["japanese"].update!(on_sale: false)

      expect(described_class.new.marks(today.yesterday)).to eq([])
      expect(described_class.new.marks(today - 2)).to eq([])
    end
  end

  describe "確認が必要な日数" do
    it "今月は当日以降で印がある日を数え、印が2つの日も1日" do
      register_off_sale(today, only: types.first(3))

      expect(described_class.new.attention_count).to eq(2)
    end

    it "そろった日は数えない" do
      register(today)

      expect(described_class.new.attention_count).to eq(1)
    end

    it "翌月は翌月の日だけを数える" do
      expect(described_class.new(next_month: true).attention_count).to eq(31)
    end
  end

  describe "選んだ日の献立" do
    it "登録の順に関係なく、和食・洋食・中華・ヘルシーの順で、未登録も含めて4件" do
      menus = register(today, only: %w[healthy western japanese])

      expect(described_class.new.selected_menus)
        .to eq([ [ "japanese", menus[2] ], [ "western", menus[1] ], [ "chinese", nil ], [ "healthy", menus[0] ] ])
    end

    it "非販売かどうかは、献立の弁当で分かる" do
      register_off_sale(today, only: %w[japanese])

      expect(described_class.new.selected_menus.first.last.bento.on_sale).to be(false)
    end

    it "過ぎた日も選べる" do
      menus = register_past(today.yesterday, only: %w[japanese])

      expect(described_class.new(date: today.yesterday).selected_menus.first).to eq([ "japanese", menus.first ])
    end
  end
end
