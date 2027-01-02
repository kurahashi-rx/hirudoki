# 基本設計の資料どうしのつながりを点検する。アプリのルートで実行する：
#   ruby .claude/skills/basic-design/check.rb
# 見るのは、リンク切れと書き漏れだけ。中身が正しいかは見ない。
problems = []

read = lambda do |path|
  next File.read(path, encoding: "UTF-8") if File.exist?(path)

  problems << "#{path} がない"
  ""
end

usecases = read.call("docs/specs/usecases.md")
features = read.call("docs/features.md")
html = read.call("docs/wireframes/all-screens.html").gsub(/<!--.*?-->/m, "")
er = read.call("docs/er.md")
common = read.call("docs/specs/common.md")
rules = read.call("docs/specs/rules.md")

# 1. 全部のユースケースが機能一覧にあるか（「U6〜U9」は U6、U7、U8、U9 と読む）
in_features = features.gsub(/([A-Z])(\d+)〜\1?(\d+)/) { ($2.to_i..$3.to_i).map { |n| "#{$1}#{n}" }.join(" ") }
usecases.scan(/^\|\s*([A-Z]\d+)\s*\|/).flatten.each do |id|
  problems << "features.md に #{id} がない" unless in_features.match?(/(?<![A-Za-z0-9])#{id}(?!\d)/)
end

# 2. 絵の中のリンクの行き先があり、どの画面も遷移図に載っているか
ids = html.scan(/<section[^>]*\sid="([^"]+)"/).flatten
ids.tally.each { |id, count| problems << "絵の id が重なっている：#{id}" if count > 1 }
(html.scan(/href="#([^"]*)"/).flatten.uniq - ids).each { |id| problems << "絵のリンク先がない：##{id}" }
in_map = html.scan(%r{<svg.*?</svg>}m).join.scan(/href="#([^"]+)"/).flatten
(ids - in_map).each { |id| problems << "遷移図に箱がない：#{id}" }

# 3. 機能一覧と絵が、もれなく対応しているか
linked = features.scan(/all-screens\.html#([\w-]+)/).flatten.uniq
(linked - ids).each { |id| problems << "features.md が指す絵がない：#{id}" }
(ids - linked).each { |id| problems << "絵が features.md から指されていない：#{id}" }

# 4. ER 図の箱と列の一覧が、同じ列になっているか。外部キーの数だけ関係の線があるか
diagram = er.scan(/```mermaid\n(.*?)```/m).join
boxes = diagram.scan(/^\s*(\w+)(?:\[[^\]]*\])?\s*\{\n(.*?)^\s*\}/m).to_h
tables = er.scan(/^####[^\n]*`(\w+)`[^\n]*\n(.*?)(?=^\#{2,4} |\z)/m).to_h
# 関係の線のうち「多」の側（外部キーを持つ側）。1対1なら右側に書く
children = diagram.scan(/^\s*(\w+)\s+([|}o]{2})--([|{o]{2})\s+(\w+)/).map do |left, left_end, right_end, right|
  left_end.include?("}") && !right_end.include?("{") ? left : right
end
problems << "er.md に図がない" if boxes.empty? && !er.empty?
(boxes.keys - tables.keys).each { |name| problems << "列の一覧がない：#{name}" }
(tables.keys - boxes.keys).each { |name| problems << "ER 図に箱がない：#{name}" }
(boxes.keys & tables.keys).each do |name|
  in_box = boxes[name].lines.map(&:split).reject(&:empty?).map(&:first)
  in_table = tables[name].scan(/^\|\s*`(\w+)`/).flatten
  different = (in_box - in_table) | (in_table - in_box)
  problems << "図と表で列が違う：#{name}（#{different.join("、")}）" if different.any?

  keys = boxes[name].lines.count { |line| line.match?(/\bFK\b/) }
  lines = children.count(name)
  problems << "外部キーと関係の線の数が違う：#{name}（外部キー #{keys}、線 #{lines}）" if keys != lines
end

# 5. 使っているルール番号が rules.md にあるか
known = rules.scan(/^\|\s*(B\d+)\s*\|/).flatten
{ "features.md" => features, "er.md" => er, "common.md" => common, "all-screens.html" => html }.each do |name, text|
  (text.scan(/(?<![A-Za-z0-9])B\d+(?![A-Za-z0-9])/).uniq - known).each { |id| problems << "#{name} の #{id} が rules.md にない" }
end

if problems.empty?
  puts "問題なし（画面 #{ids.size}、テーブル #{boxes.size}）"
else
  puts problems
  exit 1
end
