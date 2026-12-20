class Admin::BentosController < Admin::BaseController
  def index
    @bentos = Bento.ordered
  end
end
