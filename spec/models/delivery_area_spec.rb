require "rails_helper"

RSpec.describe DeliveryArea do
  def errors_on(attribute, value)
    delivery_area = build(:delivery_area, attribute => value)
    delivery_area.validate
    delivery_area.errors.where(attribute).map(&:type)
  end

  it "ファクトリーの内容で保存できる" do
    expect(build(:delivery_area)).to be_valid
  end

  describe "エリア名" do
    [ "あ", "あ" * 50 ].each do |name|
      it "#{name.length}文字は有効" do
        expect(build(:delivery_area, name: name)).to be_valid
      end
    end

    it "登録済みと同じ名前は有効" do
      create(:delivery_area, name: "渋谷区神南")

      expect(build(:delivery_area, name: "渋谷区神南")).to be_valid
    end

    [ "", " 　", nil ].each do |name|
      it "#{name.inspect} は必須のエラーになる" do
        expect(errors_on(:name, name)).to eq([ :blank ])
      end
    end

    it "51文字は長すぎるエラーになる" do
      expect(errors_on(:name, "あ" * 51)).to eq([ :too_long ])
    end
  end

  describe "郵便番号の形式" do
    %w[1500041 150-0041 １５０－００４１ 0600000].each do |postal_code|
      it "#{postal_code} は有効" do
        expect(build(:delivery_area, postal_code: postal_code)).to be_valid
      end
    end

    %w[150004 15000411 150004a].each do |postal_code|
      it "#{postal_code} は形式のエラーになる" do
        expect(errors_on(:postal_code, postal_code)).to eq([ :invalid ])
      end
    end

    [ "", nil, "-－−‐ー" ].each do |postal_code|
      it "#{postal_code.inspect} のエラーは必須の1件だけ" do
        expect(errors_on(:postal_code, postal_code)).to eq([ :blank ])
      end
    end

    it "形式のエラーは、7桁の数字で入力するよう伝える" do
      delivery_area = build(:delivery_area, postal_code: "150004")
      delivery_area.validate

      expect(delivery_area.errors.full_messages).to eq([ "郵便番号は7桁の数字で入力してください" ])
    end
  end

  describe "郵便番号をそろえる（R3）" do
    def saved_postal_code(postal_code)
      create(:delivery_area, postal_code: postal_code).reload.postal_code
    end

    it "全角の数字は半角になる" do
      expect(saved_postal_code("１５０００４１")).to eq("1500041")
    end

    { "U+002D" => "\u002D", "U+FF0D" => "\uFF0D", "U+2212" => "\u2212",
      "U+2010" => "\u2010", "U+30FC" => "\u30FC" }.each do |code, hyphen|
      it "#{code} は取り除く" do
        expect(saved_postal_code("150#{hyphen}0041")).to eq("1500041")
      end
    end

    it "5つ以外の記号（U+2015）は取り除かず、無効" do
      expect(errors_on(:postal_code, "150\u20150041")).to eq([ :invalid ])
    end

    it "前後の半角と全角の空白は取り除く" do
      expect(saved_postal_code(" \u30001500041\u3000 ")).to eq("1500041")
    end

    [ "150 0041", "150\u30000041" ].each do |postal_code|
      it "途中の空白（#{postal_code.inspect}）は取り除かず、無効" do
        expect(errors_on(:postal_code, postal_code)).to eq([ :invalid ])
      end
    end

    it "全角の数字・ハイフン・空白が混ざっていても、7桁の数字になる" do
      expect(saved_postal_code("　１５０－00４１ ")).to eq("1500041")
    end

    it "取り除いたあと6桁や8桁になると無効" do
      errors = [ "１５０－００４", "１５０－００４１１" ].map { |postal_code| errors_on(:postal_code, postal_code) }

      expect(errors).to eq([ [ :invalid ], [ :invalid ] ])
    end
  end

  describe "郵便番号の重複（R2）" do
    before { create(:delivery_area, postal_code: "1500041") }

    it "違う郵便番号なら登録できる" do
      expect(build(:delivery_area, postal_code: "1500042")).to be_valid
    end

    %w[1500041 150-0041 １５０－００４１].each do |postal_code|
      it "登録済みと同じ番号の #{postal_code} は無効" do
        expect(errors_on(:postal_code, postal_code)).to eq([ :taken ])
      end
    end

    it "無効のエリアと同じ番号も無効" do
      create(:delivery_area, :inactive, postal_code: "1070062")

      expect(errors_on(:postal_code, "1070062")).to eq([ :taken ])
    end
  end

  describe "編集するときの郵便番号の重複（R9）" do
    let!(:delivery_area) { create(:delivery_area, postal_code: "1500041") }

    %w[1500041 150-0041 １５０－００４１].each do |postal_code|
      it "自分の番号の #{postal_code} なら更新できる" do
        expect(delivery_area.update(name: "渋谷区神南一丁目", postal_code: postal_code)).to be(true)
      end
    end

    { "有効" => true, "無効" => false }.each do |label, active|
      it "ほかの#{label}のエリアの番号には変えられない" do
        create(:delivery_area, postal_code: "1500042", active: active)
        delivery_area.update(postal_code: "150-0042")

        expect(delivery_area.errors.map(&:type)).to eq([ :taken ])
      end
    end
  end

  describe "有効フラグ" do
    it "指定しなければ有効" do
      expect(described_class.new.active).to be(true)
    end

    it "無効を指定しても保存できる" do
      expect(create(:delivery_area, :inactive).reload.active).to be(false)
    end

    it "空は、例外ではなく検証エラーになる" do
      expect(errors_on(:active, "")).to eq([ :inclusion ])
    end
  end

  describe ".ordered" do
    it "登録の順に関係なく、郵便番号の小さい順に並べる" do
      third = create(:delivery_area, postal_code: "1500041")
      first = create(:delivery_area, postal_code: "0600000")
      second = create(:delivery_area, postal_code: "1070062")

      expect(described_class.ordered).to eq([ first, second, third ])
    end
  end

  describe "削除（R13）" do
    let!(:delivery_area) { create(:delivery_area) }

    { "有効" => true, "無効" => false }.each do |label, active|
      it "使われていない#{label}のエリアは消せる" do
        delivery_area.update!(active: active)

        expect { delivery_area.destroy }.to change(described_class, :count).by(-1)
      end
    end

    { "注文" => ->(area) { create(:order, delivery_area: area) },
      "キャンセル済みの注文" => ->(area) { create(:order, delivery_area: area, status: "canceled") },
      "定期注文設定" => ->(area) { create(:recurring_order, delivery_area: area) },
      "無効の定期注文設定" => ->(area) { create(:recurring_order, :inactive, delivery_area: area) } }
      .each do |label, create_reference|
      it "#{label}が1件だけでもあれば消せない" do
        instance_exec(delivery_area, &create_reference)

        expect { delivery_area.destroy }.not_to change(described_class, :count)
      end
    end
  end

  describe ".unused" do
    it "注文からも定期注文設定からも使われていないエリアだけを返す" do
      unused = create(:delivery_area)
      create(:order)
      create(:recurring_order)

      expect(described_class.unused).to eq([ unused ])
    end
  end

  describe "DB の制約" do
    let!(:delivery_area) { create(:delivery_area, postal_code: "1500041") }

    %w[150004 15000411 150004a].each do |postal_code|
      it "#{postal_code} は、検証を飛ばしても保存できない" do
        expect { delivery_area.update_column(:postal_code, postal_code) }
          .to raise_error(ActiveRecord::StatementInvalid, /delivery_areas_postal_code_seven_digits/)
      end
    end

    it "同じ郵便番号は、検証を飛ばしても2件保存できない" do
      other = create(:delivery_area, postal_code: "1500042")

      expect { other.update_column(:postal_code, "1500041") }.to raise_error(ActiveRecord::RecordNotUnique)
    end
  end
end
