require "rails_helper"

RSpec.describe User do
  def errors_on(attribute, **attributes)
    user = build(:user, **attributes)
    user.validate
    user.errors.where(attribute).map(&:type)
  end

  it "ファクトリーの内容で保存できる" do
    expect(create(:user)).to be_persisted
  end

  describe "氏名" do
    [ "a", "あ" * 50 ].each do |name|
      it "#{name.length}文字は有効" do
        expect(build(:user, name: name)).to be_valid
      end
    end

    it "登録済みと同じ名前でも有効" do
      create(:user, name: "山田太郎")

      expect(build(:user, name: "山田太郎")).to be_valid
    end

    [ "", "   ", "　" ].each do |name|
      it "#{name.inspect} は必須のエラー" do
        expect(errors_on(:name, name: name)).to eq([ :blank ])
      end
    end

    it "51文字は無効" do
      expect(errors_on(:name, name: "あ" * 51)).to eq([ :too_long ])
    end
  end

  describe "メールアドレス" do
    it "前後の空白を除き、小文字で保存する" do
      user = create(:user, email: "  Taro@Example.COM ")

      expect(user.reload.email).to eq("taro@example.com")
    end

    it "254文字は有効" do
      expect(build(:user, email: "#{'a' * 242}@example.com")).to be_valid
    end

    it "255文字は無効" do
      expect(errors_on(:email, email: "#{'a' * 243}@example.com")).to eq([ :too_long ])
    end

    it "空は必須のエラーだけ" do
      expect(errors_on(:email, email: "")).to eq([ :blank ])
    end

    [ "taro", "taro@" ].each do |email|
      it "#{email.inspect} は形式が違うので無効" do
        expect(errors_on(:email, email: email)).to eq([ :invalid ])
      end
    end

    describe "重複" do
      before { create(:user, email: "taro@example.com") }

      it "別のメールアドレスは有効" do
        expect(build(:user, email: "jiro@example.com")).to be_valid
      end

      [ "taro@example.com", "Taro@Example.com", " taro@example.com " ].each do |email|
        it "#{email.inspect} は無効" do
          expect(errors_on(:email, email: email)).to eq([ :taken ])
        end
      end
    end

    it "管理者と同じメールアドレスは有効" do
      create(:admin, email: "taro@example.com")

      expect(build(:user, email: "taro@example.com")).to be_valid
    end
  end

  describe "電話番号" do
    {
      "0312345678" => "0312345678",
      "09012345678" => "09012345678",
      "090-1234-5678" => "09012345678",
      "090 1234 5678" => "09012345678",
      "０９０－１２３４－５６７８" => "09012345678",
      "　090ー1234ー5678　" => "09012345678"
    }.each do |input, saved|
      it "#{input.inspect} は #{saved} で保存する" do
        expect(create(:user, phone_number: input).reload.phone_number).to eq(saved)
      end
    end

    [ "", " " ].each do |input|
      it "#{input.inspect} は必須のエラー" do
        expect(errors_on(:phone_number, phone_number: input)).to eq([ :blank ])
      end
    end

    [ "031234567", "090123456789", "9012345678", "090-1234-567a", "+819012345678" ].each do |input|
      it "#{input.inspect} は無効" do
        expect(errors_on(:phone_number, phone_number: input)).to eq([ :invalid ])
      end
    end
  end

  describe "パスワード" do
    [ "a" * 8, "a" * 72, " " * 8 ].each do |password|
      it "#{password.bytesize}バイトの #{password[0].inspect} の並びは有効" do
        expect(build(:user, password: password)).to be_valid
      end
    end

    it "空は必須のエラーだけ" do
      expect(errors_on(:password, password: "", password_confirmation: "password123")).to eq([ :blank ])
    end

    it "7文字は無効" do
      expect(errors_on(:password, password: "a" * 7)).to eq([ :too_short ])
    end

    it "73バイトは無効" do
      expect(errors_on(:password, password: "a" * 73)).to eq([ :password_too_long ])
    end
  end

  describe "パスワード（確認）" do
    it "空は必須のエラーだけ" do
      expect(errors_on(:password_confirmation, password_confirmation: "")).to eq([ :blank ])
    end

    it "送られないと必須のエラー" do
      expect(errors_on(:password_confirmation, password_confirmation: nil)).to eq([ :blank ])
    end

    it "違う値は無効" do
      expect(errors_on(:password_confirmation, password_confirmation: "password124")).to eq([ :confirmation ])
    end

    # has_secure_password の照合は、空白だけのパスワードを飛ばす
    it "空白だけのパスワードでも、違う値は無効" do
      expect(errors_on(:password_confirmation, password: " " * 8, password_confirmation: " " * 9))
        .to eq([ :confirmation ])
    end

    it "更新では求めない" do
      user = described_class.find(create(:user).id)

      expect(user.update(name: "別の名前")).to be(true)
    end
  end

  it "検証を飛ばしても、DB の一意インデックスが重複を防ぐ" do
    create(:user, email: "taro@example.com")
    user = build(:user, email: "taro@example.com")

    expect { user.save!(validate: false) }.to raise_error(ActiveRecord::RecordNotUnique)
  end
end
