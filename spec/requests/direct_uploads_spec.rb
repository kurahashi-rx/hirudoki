require "rails_helper"

# Active Storage が用意する直接アップロードの入口は使わない。開いていると、未ログインでもファイルを置ける
RSpec.describe "直接アップロードの入口", :aggregate_failures, type: :request do
  it "404 で、ファイルの情報を作らない" do
    blob = { filename: "a.jpg", byte_size: 10, checksum: "x", content_type: "image/jpeg" }

    expect { post "/rails/active_storage/direct_uploads", params: { blob: blob }, as: :json }
      .not_to change(ActiveStorage::Blob, :count)
    expect(response).to have_http_status(404)
  end
end
