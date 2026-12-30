# 日別献立の一覧に出す1か月分。テーブルを持たず、読んで判定するだけ（ADR-0025）
class DailyMenuCalendar
  attr_reader :selected_date, :dates

  # date: 開く日（指定がなければ nil）。今月と翌月のほかの日なら、今日を選ぶ
  # next_month: 翌月を開くか。date があるときは見ない
  def initialize(date: nil, next_month: false)
    @today = Date.current
    date = @today if date && !date.between?(@today.beginning_of_month, @today.next_month.end_of_month)
    month = date || (next_month ? @today.next_month : @today)
    @dates = month.all_month.to_a
    @menus = DailyMenu.where(served_on: month.all_month).includes(:bento).group_by(&:served_on)
    @selected_date = date || default_date(next_month)
  end

  # その日に付ける印。過ぎた日には付けない
  def marks(date)
    return [] if date < @today

    menus = menus_on(date)
    [
      (:unregistered if (bento_types - menus.map { |menu| menu.bento.bento_type }).any?),
      (:off_sale if menus.any? { |menu| !menu.bento.on_sale })
    ].compact
  end

  # 出している月の、確認が必要な日数
  def attention_count
    dates.count { |date| marks(date).any? }
  end

  # 選んだ日の [弁当タイプ, 献立] を4タイプの順に返す。未登録なら献立は nil
  def selected_menus
    by_type = menus_on(selected_date).index_by { |menu| menu.bento.bento_type }
    bento_types.map { |type| [ type, by_type[type] ] }
  end

  private

  def default_date(next_month)
    return @today unless next_month

    dates.find { |date| marks(date).any? } || dates.first
  end

  def menus_on(date)
    @menus.fetch(date, [])
  end

  def bento_types
    Bento.bento_types.keys
  end
end
