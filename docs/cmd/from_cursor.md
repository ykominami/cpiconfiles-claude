# 1) 構文チェック
ruby -c lib/icon_file_group_manager/scanning.rb
ruby -c lib/icon_file_group_manager/storage.rb
ruby -c lib/icon_file_group_manager/image_meta.rb
ruby -c lib/icon_file_group_manager/cli.rb

# 2) テスト用データ作成
mkdir -p tmp_icons/src tmp_icons/dest
printf '<svg width="16" height="16" xmlns="http://www.w3.org/2000/svg"></svg>' > tmp_icons/src/icon-16x16.svg
printf '<svg width="32" height="32" xmlns="http://www.w3.org/2000/svg"></svg>' > tmp_icons/src/icon-32x32.svg

# 3) 主要フロー検証
ruby bin/icon_manager --data tmp_icons/data.json snapshot --source tmp_icons/src
ruby bin/icon_manager --data tmp_icons/data.json history build
ruby bin/icon_manager --data tmp_icons/data.json group list --state enabled
ruby bin/icon_manager --data tmp_icons/data.json copy --source tmp_icons/src --dest tmp_icons/dest --sizes 16x16,32x32
ruby bin/icon_manager --data tmp_icons/data.json storage save --out tmp_icons/export.json
ruby bin/icon_manager --data tmp_icons/data.json snapshot show --source tmp_icons/src --seq 1

# 4) JSON出力互換確認
ruby bin/icon_manager --format json scan --source tmp_icons/src
ruby bin/icon_manager --data tmp_icons/data.json --format json group list --state enabled
ruby bin/icon_manager --data tmp_icons/data.json --format json snapshot show --source tmp_icons/src --seq 1

# 5) 後片付け
rm -rf tmp_icons