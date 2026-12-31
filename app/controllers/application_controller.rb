class ApplicationController < ActionController::Base
  include UserAuthentication

  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  allow_browser versions: :modern

  # Changes to the importmap will invalidate the etag for HTML responses
  stale_when_importmap_changes

  before_action :reject_null_bytes

  private
    # NUL 文字は PostgreSQL や bcrypt に渡ると例外（500）になる。画面の操作では入らないので、
    # 改ざんされた送信とみなし、項目ごとのエラーは出さずに弾く
    def reject_null_bytes
      head :unprocessable_entity if null_byte?(request.parameters)
    end

    def null_byte?(value)
      case value
      when String then value.include?("\0")
      when Array then value.any? { |item| null_byte?(item) }
      when Hash then value.values.any? { |item| null_byte?(item) }
      # ファイル名は、そのまま DB に保存される
      when ActionDispatch::Http::UploadedFile then unstorable_filename?(value.original_filename)
      else false
      end
    end

    # NUL 文字と同じく、UTF-8 でない名前も PostgreSQL が受け付けずに 500 になる
    def unstorable_filename?(filename)
      name = filename.dup.force_encoding(Encoding::UTF_8)
      !name.valid_encoding? || name.include?("\0")
    end
end
