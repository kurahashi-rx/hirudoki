# Rails が作る日時の列を timestamptz にする（ADR-0014）。
# Rails の接続のタイムゾーンは既定の UTC のままにする。日本時間にすると、
# Rails がオフセットなしで送る UTC の値が日本時間と解釈され、9時間ずれて保存される。
ActiveSupport.on_load(:active_record_postgresqladapter) do
  self.datetime_type = :timestamptz
end
