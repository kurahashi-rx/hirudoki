# テストで使う画像ファイルを、その場で作る（リポジトリに画像を置かない）
module ImageFileHelper
  # size を渡すと、そのバイト数になるまで末尾を埋める。末尾に余分があっても画像として開ける
  def image_path(name = "bento.jpg", size: nil)
    require "vips"
    path = image_dir.join(name)
    Vips::Image.black(400, 300, bands: 3).write_to_file(path.to_s)
    File.truncate(path, size) if size
    path.to_s
  end

  # 中身が画像ではないファイル
  def text_path(name, content = "これは画像ではない")
    path = image_dir.join(name)
    File.write(path, content)
    path.to_s
  end

  def upload(path, content_type = "image/jpeg")
    Rack::Test::UploadedFile.new(path, content_type)
  end

  private
    def image_dir
      Rails.root.join("tmp/spec_images").tap { |dir| FileUtils.mkdir_p(dir) }
    end
end

RSpec.configure do |config|
  config.include ImageFileHelper
end
