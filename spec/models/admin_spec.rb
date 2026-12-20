require "rails_helper"

RSpec.describe Admin do
  it "ファクトリーの内容で保存できる" do
    expect(build(:admin)).to be_valid
  end

  describe "必須項目" do
    %i[name email password].each do |attribute|
      it "#{attribute} が空だと無効" do
        admin = build(:admin, attribute => "")

        admin.validate
        expect(admin.errors).to be_of_kind(attribute, :blank)
      end
    end
  end

  describe "氏名の長さ" do
    it "50文字は有効" do
      expect(build(:admin, name: "あ" * 50)).to be_valid
    end

    it "51文字は無効" do
      admin = build(:admin, name: "あ" * 51)

      admin.validate
      expect(admin.errors).to be_of_kind(:name, :too_long)
    end
  end

  describe "メールアドレス" do
    it "形式が正しければ有効" do
      expect(build(:admin, email: "admin@example.com")).to be_valid
    end

    [ "admin", "admin@" ].each do |email|
      it "#{email.inspect} は形式が違うので無効" do
        admin = build(:admin, email: email)

        admin.validate
        expect(admin.errors).to be_of_kind(:email, :invalid)
      end
    end

    it "前後の空白を除き、小文字で保存する" do
      admin = create(:admin, email: "  Admin@Example.COM ")

      expect(admin.reload.email).to eq("admin@example.com")
    end

    it "大文字小文字だけが違うものは重複で無効" do
      create(:admin, email: "admin@example.com")
      admin = build(:admin, email: "ADMIN@Example.com")

      admin.validate
      expect(admin.errors).to be_of_kind(:email, :taken)
    end

    it "検証を飛ばしても、DB の一意インデックスが重複を防ぐ" do
      create(:admin, email: "admin@example.com")
      admin = build(:admin, email: "admin@example.com")

      expect { admin.save!(validate: false) }.to raise_error(ActiveRecord::RecordNotUnique)
    end
  end

  describe "パスワードの長さ" do
    it "7文字は無効" do
      admin = build(:admin, password: "a" * 7)

      admin.validate
      expect(admin.errors).to be_of_kind(:password, :too_short)
    end

    it "8文字は有効" do
      expect(build(:admin, password: "a" * 8)).to be_valid
    end

    it "72バイトは有効" do
      expect(build(:admin, password: "a" * 72)).to be_valid
    end

    it "73バイトは無効" do
      admin = build(:admin, password: "a" * 73)

      admin.validate
      expect(admin.errors).to be_of_kind(:password, :password_too_long)
    end

    it "文字数が少なくても、複数バイト文字で73バイトなら無効" do
      password = "#{'あ' * 24}a" # 25文字、73バイト
      admin = build(:admin, password: password)

      admin.validate
      expect(admin.errors).to be_of_kind(:password, :password_too_long)
    end
  end

  it "更新でパスワードを渡さないときは、パスワードを確かめない" do
    admin = described_class.find(create(:admin).id) # 読み直すと password は nil

    expect(admin.update(name: "別の名前")).to be(true)
  end

  it "authenticate_by は大文字のメールアドレスでも見つける" do
    admin = create(:admin, email: "admin@example.com", password: "password123")

    expect(described_class.authenticate_by(email: "ADMIN@Example.com", password: "password123")).to eq(admin)
  end
end
