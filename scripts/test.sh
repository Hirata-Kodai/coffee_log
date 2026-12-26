#!/bin/zsh
# シミュレータでユニットテストを実行し、続けて Release ビルドが通るかを確認する。
# テストは Debug でビルドするため、Debug 限定のコードを Release から参照する誤りはテストだけでは見つからない。
# テストが失敗したとき xcodebuild が終了しないことがあるため、それぞれ 300 秒で強制終了する。
# どちらかが失敗すると、終了コードは 0 以外になる。
# 使い方: scripts/test.sh [シミュレータ名]   （既定: iPhone 17）
cd "$(dirname "$0")/.." || exit 1
DEVICE="${1:-iPhone 17}"

perl -e 'alarm 300; exec @ARGV' xcodebuild test -scheme CoffeeLog \
  -destination "platform=iOS Simulator,name=${DEVICE}" 2>&1 \
  | grep -E "error:|✔ Test |✘ Test|TEST (SUCCEEDED|FAILED)" | grep -v "Test run"
test_status=${pipestatus[1]}

echo "Release ビルドを確認中"
perl -e 'alarm 300; exec @ARGV' xcodebuild build -scheme CoffeeLog -configuration Release \
  -destination "generic/platform=iOS Simulator" 2>&1 \
  | grep -E "error:|BUILD (SUCCEEDED|FAILED)"
release_status=${pipestatus[1]}

(( test_status == 0 && release_status == 0 ))
