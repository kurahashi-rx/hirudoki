module Admin::DailyMenusHelper
  # 献立の弁当の選択肢。販売中の弁当に、編集中の献立の弁当が非販売ならそれも足す
  def daily_menu_bento_options(daily_menu, bento_type)
    bentos = Bento.on_sale.where(bento_type: bento_type).ordered.to_a
    bentos.unshift(daily_menu.saved_bento) if daily_menu.persisted? && !daily_menu.saved_bento.on_sale?
    bentos.map { |bento| [ bento_name_with_sale_status(bento), bento.id ] }
  end

  def bento_name_with_sale_status(bento)
    bento.on_sale? ? bento.name : t("admin.daily_menus.form.off_sale_bento", name: bento.name)
  end

  # 注文があるときの文は、理由から始めるので、項目名を前に付けない
  def daily_menu_bento_error_messages(daily_menu)
    daily_menu.errors.where(:bento).map { |error| error.type == :used_in_orders ? error.message : error.full_message }
  end
end
