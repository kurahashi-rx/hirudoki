require "rails_helper"

RSpec.describe Order, :aggregate_failures do
  # 2027年1月5日（火）の締切より前
  before { travel_to Time.zone.local(2027, 1, 5, 9, 0) }

  let(:user) { create(:user) }
  let(:bento) { create(:bento) }
  let(:daily_menu) { create(:daily_menu, bento: bento) }
  let(:area) { create(:delivery_area) }

  def build_order(menu: daily_menu, **attributes)
    described_class.new(user: user, daily_menu: menu, delivery_area: area, quantity: 1,
                        delivery_address: "1-2-3", seen_bento_id: menu.bento_id, **attributes)
  end

  def messages(order)
    order.errors.full_messages
  end

  # 同じ提供日の、別の弁当の献立
  def another_menu
    create(:daily_menu, bento: create(:bento, :western))
  end

  describe "入力項目" do
    def errors_for(attribute, value)
      order = build_order
      order[attribute] = value
      order.valid?
      order.errors[attribute]
    end

    it "個数は1〜3の整数を通す" do
      [ 1, "3" ].each { |value| expect(errors_for(:quantity, value)).to be_empty, value.inspect }
    end

    it "個数の範囲外や整数でない値は、エラー1件で弾く" do
      [ nil, "", 0, 4, -1, "1.5", "abc", 3_000_000_000 ].each do |value|
        expect(errors_for(:quantity, value).size).to eq(1), value.inspect
      end
    end

    it "配達エリアの未選択は、エラー1件で弾く" do
      order = build_order(delivery_area: nil)
      order.valid?

      expect(order.errors[:delivery_area].size).to eq(1)
    end

    it "配達先住所は1文字と200文字を通す" do
      [ "a", "あ" * 200 ].each { |value| expect(errors_for(:delivery_address, value)).to be_empty }
    end

    it "配達先住所の空、空白だけ、201文字は弾く" do
      [ "", "   ", "　　", "あ" * 201 ].each do |value|
        expect(errors_for(:delivery_address, value).size).to eq(1), value.inspect
      end
    end
  end

  describe "残数" do
    it "注文済と受取済を数え、キャンセル済は数えない" do
      menu = create(:daily_menu, max_quantity: 10)
      %w[ordered received canceled].each { |status| create(:order, daily_menu: menu, quantity: 2, status: status) }

      expect(menu.remaining).to eq(6)
    end

    it "注文の合計が上限を超えたら0にする" do
      menu = create(:daily_menu, max_quantity: 2)
      create(:order, daily_menu: menu, quantity: 3)

      expect(menu.remaining).to eq(0)
    end
  end

  describe "#place" do
    it "単価、割引単価、合計を控えて保存する" do
      order = build_order(quantity: 3, unit_price: 1, unit_discount: 1, total_price: 1)

      expect(order.place).to be(true)
      expect(order.reload).to have_attributes(unit_price: 680, unit_discount: 0, total_price: 2203, status: "ordered")
    end

    it "弁当の価格や税率をあとで変えても、合計は変わらない" do
      order = build_order
      order.place
      bento.update!(price: 1000)
      stub_const("OrderPrice::TAX_RATE_PERCENT", 10)

      expect(order.reload).to have_attributes(unit_price: 680, total_price: 734)
    end

    # 確認や保存がロックより前に出ると、同時に送られたときに上限を超える
    def sql_of
      statements = []
      record = ->(event) { statements << event.payload[:sql] }
      ActiveSupport::Notifications.subscribed(record, "sql.active_record") { yield }
      statements
    end

    it "利用者、献立の順に行をロックしてから、合計を数えて保存する" do
      order = build_order
      statements = sql_of { order.place }
      locks = statements.each_index.select { |i| statements[i].include?("FOR UPDATE") }

      expect(locks.map { |i| statements[i][/FROM "(\w+)"/, 1] }).to eq([ "users", "daily_menus" ])
      expect(statements.index { |sql| sql.match?(/SUM\(|INSERT INTO/) }).to be > locks.last
    end

    it "入力に誤りがあれば保存しない" do
      expect { expect(build_order(quantity: "abc").place).to be(false) }.not_to change(described_class, :count)
    end
  end

  describe "注文できる条件" do
    def expect_rejected(order, message)
      expect(order.place).to be(false)
      expect(messages(order)).to eq([ message ])
    end

    it "非販売の弁当は弾く" do
      daily_menu
      bento.update!(on_sale: false)

      expect_rejected(build_order, "この弁当は販売を終了しました")
    end

    it "当日の10:00ちょうどは通る" do
      travel_to Time.zone.local(2027, 1, 5, 10, 0, 0)

      expect(build_order.place).to be(true)
    end

    it "10:00を少しでも過ぎたら弾く" do
      travel_to Time.zone.local(2027, 1, 5, 10, 0, Rational(1, 2)), with_usec: true

      expect_rejected(build_order, "締切（10:00）を過ぎました")
    end

    it "前日の献立は弾く" do
      menu = daily_menu
      travel_to Time.zone.local(2027, 1, 6, 0, 0)

      expect_rejected(build_order(menu: menu), "締切（10:00）を過ぎました")
    end

    it "14日先は通り、15日先は弾く" do
      # 献立の登録は翌月末までなので、15日先も登録できる
      expect(build_order(menu: create(:daily_menu, served_on: Date.new(2027, 1, 19))).place).to be(true)
      expect_rejected(build_order(menu: create(:daily_menu, served_on: Date.new(2027, 1, 20))),
                      "注文できるのは14日先までです")
    end

    it "残数と同じ個数は通る" do
      daily_menu.update!(max_quantity: 2)

      expect(build_order(quantity: 2).place).to be(true)
    end

    it "残数より多い個数は弾く" do
      daily_menu.update!(max_quantity: 2)
      order = build_order(quantity: 3)

      expect(order.place).to be(false)
      expect(order.errors[:quantity]).to eq([ "残りが2個になりました。個数を減らしてください" ])
    end

    it "残数が0なら弾く" do
      daily_menu.update!(max_quantity: 0)

      expect_rejected(build_order, "売り切れました")
    end

    it "同じ日は、別の弁当と合わせて3個まで" do
      create(:order, user: user, daily_menu: another_menu, quantity: 2)

      expect(build_order(quantity: 1).tap(&:place)).to be_persisted
    end

    it "同じ日の合計が3個を超える個数は弾く" do
      create(:order, user: user, daily_menu: another_menu, quantity: 2)
      order = build_order(quantity: 2)

      expect(order.place).to be(false)
      expect(order.errors[:quantity]).to eq([ "同じ日に注文できるのは、あと1個です" ])
    end

    it "同じ日に3個注文していたら弾く" do
      create(:order, user: user, daily_menu: another_menu, quantity: 3)

      expect_rejected(build_order, "1月5日（火）は、もう3個注文しています")
    end

    it "[order-R11] 受取済の注文も、同じ日の合計に数える" do
      create(:order, user: user, daily_menu: another_menu, quantity: 3, status: "received")

      expect_rejected(build_order, "1月5日（火）は、もう3個注文しています")
    end

    it "キャンセル済み、ほかの日、ほかの利用者の注文は、合計に数えない" do
      create(:order, user: user, daily_menu: another_menu, quantity: 3, status: "canceled")
      create(:order, user: user, daily_menu: create(:daily_menu, served_on: Date.new(2027, 1, 6)), quantity: 3)
      create(:order, daily_menu: daily_menu, quantity: 3)

      expect(build_order(quantity: 3).place).to be(true)
    end

    it "条件が重なるときは、販売の状態を先に伝える" do
      daily_menu.update!(max_quantity: 0)
      bento.update!(on_sale: false)

      expect_rejected(build_order, "この弁当は販売を終了しました")
    end

    it "無効な配達エリアは弾く" do
      area.update!(active: false)
      order = build_order

      expect(order.place).to be(false)
      expect(order.errors[:delivery_area]).to be_present
    end

    it "存在しない配達エリアは、エラー1件で弾く" do
      order = build_order(delivery_area: nil, delivery_area_id: 0)

      expect(order.place).to be(false)
      expect(order.errors[:delivery_area].size).to eq(1)
    end

    it "注文したあとでエリアが無効になっても、注文は更新できる" do
      order = build_order
      order.place
      area.update!(active: false)

      expect(order.update(status: "received")).to be(true)
    end
  end

  describe "DB の制約" do
    [ 0, 4 ].each do |quantity|
      it "個数が#{quantity}の注文は、検証を飛ばしても保存できない" do
        order = create(:order)

        expect { order.update_column(:quantity, quantity) }
          .to raise_error(ActiveRecord::StatementInvalid, /orders_quantity_valid/)
      end
    end

    it "決まっていないステータスは、検証を飛ばしても保存できない" do
      order = create(:order)

      expect { order.update_column(:status, "shipped") }
        .to raise_error(ActiveRecord::StatementInvalid, /orders_status_valid/)
    end
  end

  describe "画面を開いたあとの献立の変更" do
    # 同じ献立を、管理者が別の画面で変えたことにする
    def change_menu(**attributes)
      DailyMenu.find(daily_menu.id).update!(attributes)
    end

    it "その献立の弁当が変わっていたら、ほかの理由より先に伝えて弾く" do
      order = build_order
      change_menu(bento: create(:bento), max_quantity: 0)

      expect(order.place).to be(false)
      expect(messages(order)).to eq([ "献立が変わりました。献立一覧から選び直してください" ])
    end

    it "その献立の提供数上限だけが変わったときは、残数が足りれば注文できる" do
      order = build_order
      change_menu(max_quantity: 1)

      expect(order.place).to be(true)
    end

    it "同じ日の別のタイプの献立と、別の日の献立が変わっても注文できる" do
      order = build_order
      another_menu.update!(bento: create(:bento, :western))
      create(:daily_menu, served_on: Date.new(2027, 1, 6)).destroy!

      expect(order.place).to be(true)
    end

    it "見ていた弁当が分からない値なら弾く" do
      [ nil, "", "abc", "0" ].each do |id|
        order = build_order(seen_bento_id: id)

        expect(order.place).to be(false), id.inspect
        expect(messages(order)).to eq([ "献立が変わりました。献立一覧から選び直してください" ])
      end
    end
  end

  describe ".recent_first（R3）" do
    def order_on(date, created_at:)
      daily_menu = DailyMenu.find_by(served_on: date) || create(:daily_menu, served_on: date)
      create(:order, daily_menu: daily_menu, created_at: created_at)
    end

    it "提供日の新しい順に並べる。後から作った注文でも、提供日が前なら下" do
      later_menu = order_on(Date.new(2027, 1, 7), created_at: 2.days.ago)
      earlier_menu = order_on(Date.new(2027, 1, 6), created_at: 1.day.ago)

      expect(described_class.recent_first).to eq([ later_menu, earlier_menu ])
    end

    it "同じ提供日なら、後から作った注文が上" do
      new_order = order_on(Date.new(2027, 1, 6), created_at: 1.day.ago)
      old_order = order_on(Date.new(2027, 1, 6), created_at: 2.days.ago)

      expect(described_class.recent_first).to eq([ new_order, old_order ])
    end
  end
end
