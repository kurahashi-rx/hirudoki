module ApplicationHelper
  # エラーの文の id。shared/_field_errors と、入力欄の aria-describedby で同じ値を使う
  def field_errors_id(record, attribute)
    "#{record.model_name.param_key}_#{attribute}_errors"
  end

  # 入力欄に付ける aria 属性。エラーがあれば、誤りがあることとエラーの文を読み上げで伝える。
  # hint には、入力欄の下に出す説明の id を渡す
  def field_aria(record, attribute, hint: nil)
    return { describedby: hint } if record.errors[attribute].empty?

    { invalid: true, describedby: [ hint, field_errors_id(record, attribute) ].compact.join(" ") }
  end
end
