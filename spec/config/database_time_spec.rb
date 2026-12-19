require "rails_helper"

RSpec.describe "DB の日時" do # rubocop:disable RSpec/DescribeClass -- クラスではなく設定を確かめる
  let(:connection) { ActiveRecord::Base.connection }
  let(:probe) do
    Class.new(ActiveRecord::Base) { self.table_name = "time_probes" }
  end
  let(:time) { Time.zone.local(2026, 12, 20, 9, 30) }

  before do
    connection.create_table(:time_probes, temporary: true) { |t| t.datetime :at }
  end

  it "日時の列が timestamptz になる" do
    expect(connection.columns(:time_probes).find { |c| c.name == "at" }.sql_type).to eq("timestamp(6) with time zone")
  end

  it "保存した時刻がずれない" do
    probe.create!(at: time)

    expect(connection.select_value("select extract(epoch from at)::bigint from time_probes")).to eq(time.to_i)
  end
end
