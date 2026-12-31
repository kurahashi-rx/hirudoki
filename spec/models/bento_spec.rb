require "rails_helper"

RSpec.describe Bento do
  it "ファクトリーの内容で保存できる" do
    expect(build(:bento)).to be_valid
  end

  describe "必須項目" do
    %i[name bento_type price position].each do |attribute|
      it "#{attribute} が空だと無効" do
        bento = build(:bento, attribute => nil)

        bento.validate
        expect(bento.errors).to be_of_kind(attribute, :blank)
      end
    end

    it "弁当名が空白だけだと無効" do
      bento = build(:bento, name: " 　")

      bento.validate
      expect(bento.errors).to be_of_kind(:name, :blank)
    end
  end

  describe "文字数" do
    it "弁当名は50文字まで有効" do
      expect(build(:bento, name: "あ" * 50)).to be_valid
    end

    it "弁当名は51文字だと無効" do
      bento = build(:bento, name: "あ" * 51)

      bento.validate
      expect(bento.errors).to be_of_kind(:name, :too_long)
    end

    it "説明は500文字まで有効" do
      expect(build(:bento, description: "あ" * 500)).to be_valid
    end

    it "説明は501文字だと無効" do
      bento = build(:bento, description: "あ" * 501)

      bento.validate
      expect(bento.errors).to be_of_kind(:description, :too_long)
    end

    # ブラウザは、複数行の入力欄の改行を CRLF（2文字）で送る
    it "説明の改行は1文字と数え、改行を含めて500文字まで有効" do
      expect(build(:bento, description: "#{'あ' * 249}\r\n#{'い' * 250}")).to be_valid
    end

    it "説明は、改行を含めて501文字だと無効" do
      bento = build(:bento, description: "#{'あ' * 250}\r\n#{'い' * 250}")

      bento.validate
      expect(bento.errors).to be_of_kind(:description, :too_long)
    end

    it "説明の改行は LF にそろえて保存する" do
      bento = create(:bento, description: "一行目\r\n二行目")

      expect(bento.reload.description).to eq("一行目\n二行目")
    end
  end

  describe "価格" do
    [ 0, 100_000 ].each do |price|
      it "#{price} は有効" do
        expect(build(:bento, price: price)).to be_valid
      end
    end

    [ -1, 100_001, 680.5, "abc", "６８０" ].each do |price|
      it "#{price.inspect} は無効" do
        bento = build(:bento, price: price)

        bento.validate
        expect(bento.errors).to include(:price)
      end
    end
  end

  describe "表示順" do
    it "1 は有効" do
      expect(build(:bento, position: 1)).to be_valid
    end

    it "100000 は有効" do
      expect(build(:bento, position: 100_000)).to be_valid
    end

    [ 0, -1, 1.5, 100_001, 3_000_000_000 ].each do |position|
      it "#{position} は無効" do
        bento = build(:bento, position: position)

        bento.validate
        expect(bento.errors).to include(:position)
      end
    end
  end

  it "販売フラグが空だと、例外ではなく無効になる" do
    bento = build(:bento, on_sale: "")

    bento.validate
    expect(bento.errors).to be_of_kind(:on_sale, :inclusion)
  end

  it "タイプが未選択のときのエラーは「入力してください」の1件だけ" do
    bento = build(:bento, bento_type: "")

    bento.validate
    expect(bento.errors.where(:bento_type).map(&:type)).to eq([ :blank ])
  end

  it "4つ以外のタイプは、例外ではなく無効になる" do
    bento = build(:bento, bento_type: "french")

    bento.validate
    expect(bento.errors).to be_of_kind(:bento_type, :inclusion)
  end

  it "販売フラグの既定は true" do
    expect(described_class.new.on_sale).to be(true)
  end

  it "タイプの表示名を日本語で引ける" do
    names = described_class.bento_types.keys.map { |type| described_class.human_attribute_name("bento_types.#{type}") }

    expect(names).to eq(%w[和食 洋食 中華 ヘルシー])
  end

  describe ".ordered" do
    it "表示順の昇順で、同じ表示順なら id の昇順に並べる" do
      second = create(:bento, position: 2)
      third = create(:bento, position: 2)
      first = create(:bento, position: 1)
      second.touch # 更新すると、指定のない並びは登録順と変わりうる

      expect(described_class.ordered).to eq([ first, second, third ])
    end
  end

  describe ".on_sale" do
    it "販売中の弁当だけを返す" do
      on_sale = create(:bento)
      create(:bento, :off_sale)

      expect(described_class.on_sale).to contain_exactly(on_sale)
    end
  end

  describe "DB の CHECK 制約" do
    it "insert でも、負の価格は入らない" do
      attributes = attributes_for(:bento, price: -1)

      expect { described_class.insert(attributes) }
        .to raise_error(ActiveRecord::StatementInvalid, /bentos_price_non_negative/)
    end

    it "価格が負の値は、検証を飛ばしても保存できない" do
      bento = create(:bento)

      expect { bento.update_column(:price, -1) }
        .to raise_error(ActiveRecord::StatementInvalid, /bentos_price_non_negative/)
    end

    it "4つ以外のタイプは、検証を飛ばしても保存できない" do
      bento = create(:bento)

      expect { bento.update_column(:bento_type, "french") }
        .to raise_error(ActiveRecord::StatementInvalid, /bentos_bento_type_valid/)
    end
  end

  describe "献立で使われている弁当のタイプ変更" do
    let(:bento) { create(:bento) }

    it "献立がなければ変えられる" do
      expect(bento.update(bento_type: "western")).to be(true)
    end

    it "過ぎた日の献立が1件あるだけでも、変えられない", :aggregate_failures do
      travel_to(1.week.ago) { create(:daily_menu, bento: bento) }

      expect(bento.update(bento_type: "western")).to be(false)
      expect(bento.errors.where(:bento_type).map(&:type)).to eq([ :used_in_daily_menus ])
    end

    it "タイプが同じままなら、ほかの項目は変えられる" do
      create(:daily_menu, bento: bento)

      expect(bento.update(bento_type: "japanese", name: "焼き鮭弁当", price: 750)).to be(true)
    end

    { "" => :blank, "french" => :inclusion }.each do |value, type|
      it "#{value.inspect} を送ったときのエラーは1件だけ" do
        create(:daily_menu, bento: bento)

        bento.update(bento_type: value)

        expect(bento.errors.where(:bento_type).map(&:type)).to eq([ type ])
      end
    end
  end

  describe "削除" do
    let!(:bento) { create(:bento) }

    it "献立で使われていなければ消せる" do
      expect { bento.destroy }.to change(described_class, :count).by(-1)
    end

    it "献立が1件でもあれば、注文がなくても消せない" do
      create(:daily_menu, bento: bento)

      expect { bento.destroy }.not_to change(described_class, :count)
    end

    it "キャンセル済みの注文しかなくても消せない" do
      create(:order, daily_menu: create(:daily_menu, bento: bento), status: "canceled")

      expect { bento.destroy }.not_to change(described_class, :count)
    end
  end

  describe "画像" do
    def image_errors(path)
      bento = build(:bento, image: upload(path))
      bento.validate
      bento.errors.where(:image).map(&:type)
    end

    it "なくても有効" do
      expect(build(:bento)).to be_valid
    end

    %w[bento.jpg bento.png bento.webp].each do |name|
      it "#{name} は有効" do
        expect(image_errors(image_path(name))).to be_empty
      end
    end

    it "ちょうど 10MB は有効" do
      expect(image_errors(image_path(size: 10.megabytes))).to be_empty
    end

    it "10MB を1バイト超えると無効" do
      expect(image_errors(image_path(size: 10.megabytes + 1))).to eq([ :too_large ])
    end

    it "GIF は無効" do
      expect(image_errors(image_path("bento.gif"))).to eq([ :invalid_type ])
    end

    { "SVG" => [ "bento.svg", '<svg xmlns="http://www.w3.org/2000/svg" width="1" height="1"/>' ],
      "HEIC" => [ "bento.heic", "\u0000\u0000\u0000\u0018ftypheic\u0000\u0000\u0000\u0000" ],
      "PDF" => [ "bento.pdf", "%PDF-1.7" ] }.each do |type, (name, content)|
      it "#{type} は無効" do
        expect(image_errors(text_path(name, content))).to eq([ :invalid_type ])
      end
    end

    { "0バイトのファイル" => "", "名前だけ .jpg の文章" => "これは画像ではない" }.each do |label, content|
      it "#{label}は無効" do
        expect(image_errors(text_path("broken.jpg", content))).to eq([ :unreadable ])
      end
    end

    it "保存済みの画像は確かめ直さず、ほかの項目を更新できる" do
      bento = build(:bento, image: upload(image_path("bento.gif"), "image/gif"))
      bento.save!(validate: false)

      expect(described_class.find(bento.id).update(on_sale: false)).to be(true)
    end
  end
end
