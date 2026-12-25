#!/bin/bash
# 스토어 그림의 원본 화면을 찍는다. 사용법: scripts/take_screenshots.sh <시뮬레이터 UDID> <iphone|ipad> <BoneChain.app 경로>
set -e
cd "$(dirname "$0")/.."
U=$1; KIND=$2; APP=$3; ID=com.leeo.BoneChain
xcrun simctl boot "$U" 2>/dev/null || true
xcrun simctl bootstatus "$U" >/dev/null
xcrun simctl status_bar "$U" override --time 9:41 --batteryState charged --batteryLevel 100 --cellularBars 4 --wifiBars 3
xcrun simctl install "$U" "$APP"
FAILED=0
for LANG_ in ko en; do
  OUT=docs/screenshots/raw/$KIND/$LANG_; mkdir -p "$OUT"
  shot() {
    local name=$1; shift
    xcrun simctl launch --terminate-running-process "$U" $ID "$@" -AppleLanguages "($LANG_)" >/dev/null
    sleep 5
    # 못 찍은 그림을 성공으로 넘기지 않는다: 옛 그림이 남아 있어도 끝 코드 1 이다.
    xcrun simctl io "$U" screenshot "$OUT/$name.png" >/dev/null 2>&1 || { echo "❌ $OUT/$name.png"; FAILED=1; }
  }
  shot 01-map -homeMode body -demoRegion c -demoSpot heart
  shot 02-closeup -homeMode body -demoRegion c -demoSpot heart -demoDetail YES
  shot 03-body -homeMode body
  shot 04-relation -demoSession YES -demoStudy c2 -demoStage relation
  shot 05-subjects -homeMode subjects
done
exit $FAILED
