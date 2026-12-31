# 利用者と管理者のログインで共通の回数制限（ADR-0018）。回数はコントローラーごとに別に数える
module LoginRateLimit
  extend ActiveSupport::Concern

  included do
    rate_limit to: 10, within: 3.minutes, only: :create, with: :reject_too_many_attempts
  end

  private
    def reject_too_many_attempts
      flash.now[:alert] = t(".too_many_attempts")
      render :new, status: :too_many_requests
    end
end
