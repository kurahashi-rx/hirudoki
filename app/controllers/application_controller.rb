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
      when ActionDispatch::Http::UploadedFile then value.original_filename.include?("\0")
      else false
      end
    end
end
