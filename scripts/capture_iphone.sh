#!/bin/zsh
# 아이폰 6.9" 원본 캡처 (1320×2868) → docs/screenshots/raw/<언어>/0N-….png. 올라가지 않는다.
# 찍은 뒤: python3 scripts/make_marketing_screenshots.py, python3 scripts/make_creative_assets.py
#
# 사용법: zsh scripts/capture_iphone.sh <iPhone 6.9" 시뮬레이터 UDID> [앱 언어 ...]   (언어를 안 주면 24개 모두)
#   - Debug 빌드가 build/dd/Build/Products/Debug-iphonesimulator/{Moa,MoaClip}.app 에 있어야 한다
#     (DD=<폴더> 로 바꿀 수 있다). 장면 인자(-moa-…) · MOA_DEMO_DIR 는 DEBUG 전용이다.
#   - 일부만 다시: ONLY="clip list" zsh scripts/capture_iphone.sh <UDID> de
#   - 사진은 시뮬레이터 사진 보관함에 원래 있는 견본을 쓴다.
set -u
cd "$(dirname "$0")/.."

DEV=$1; shift
DD=${DD:-build/dd}
APP=$DD/Build/Products/Debug-iphonesimulator/Moa.app
CLIP=$DD/Build/Products/Debug-iphonesimulator/MoaClip.app
BUNDLE=com.leeo.moa
CLIP_BUNDLE=com.leeo.moa.Clip
ALL=(ko en en-GB ja zh-Hans zh-Hant ru es de fr it pt-BR th vi cs da el fi id nb nl pl sv tr)
if (( $# )); then LANGS=($@); else LANGS=($ALL); fi

# 번호 순서가 스토어에 보이는 순서다 (make_marketing_screenshots.py 의 SHOTS 와 같다)
SCENES=(qr clip grid viewer list)
args_of() {
  case $1 in
    qr)     echo "-moa-screenshots -moa-open-first" ;;
    grid)   echo "-moa-screenshots -moa-open-first -moa-scroll-to-photos" ;;
    viewer) echo "-moa-screenshots -moa-open-first -moa-open-photo" ;;
    list)   echo "-moa-screenshots" ;;
  esac
}

t() { perl -e 'alarm shift; exec @ARGV' "$@"; }   # 시뮬레이터가 멈추면 기다리지 않는다

locale_of() {
  case $1 in
    ko) echo ko_KR ;; en) echo en_US ;; en-GB) echo en_GB ;; zh-Hans) echo zh_CN ;; zh-Hant) echo zh_TW ;;
    ja) echo ja_JP ;; ru) echo ru_RU ;; es) echo es_ES ;; de) echo de_DE ;; fr) echo fr_FR ;; it) echo it_IT ;;
    pt-BR) echo pt_BR ;; th) echo th_TH ;; vi) echo vi_VN ;; cs) echo cs_CZ ;; da) echo da_DK ;; el) echo el_GR ;;
    fi) echo fi_FI ;; id) echo id_ID ;; nb) echo nb_NO ;; nl) echo nl_NL ;; pl) echo pl_PL ;; sv) echo sv_SE ;;
    tr) echo tr_TR ;; *) echo en_US ;;
  esac
}

t 120 xcrun simctl boot $DEV 2>/dev/null
t 300 xcrun simctl bootstatus $DEV -b >/dev/null
t 30 xcrun simctl ui $DEV appearance light
t 60 xcrun simctl status_bar $DEV override --time 9:41 --dataNetwork wifi --wifiMode active --wifiBars 3 \
  --cellularMode active --cellularBars 4 --batteryState charged --batteryLevel 100 >/dev/null 2>&1
# App Clip 이 "이미 보낸 사진" 으로 보여 줄 그림 — 시뮬레이터 사진 보관함의 견본
export SIMCTL_CHILD_MOA_DEMO_DIR=$HOME/Library/Developer/CoreSimulator/Devices/$DEV/data/Media/DCIM/100APPLE

for lang in $LANGS; do
  echo "▸ $lang"
  # 견본 이벤트는 처음 켤 때 그 언어 이름으로 한 번만 만들어진다 → 언어마다 지우고 새로 깐다
  t 120 xcrun simctl uninstall $DEV $BUNDLE 2>/dev/null
  t 120 xcrun simctl uninstall $DEV $CLIP_BUNDLE 2>/dev/null
  t 300 xcrun simctl install $DEV $APP || { echo "설치 실패"; exit 1; }
  t 300 xcrun simctl install $DEV $CLIP || { echo "클립 설치 실패"; exit 1; }
  t 30 xcrun simctl privacy $DEV grant photos $BUNDLE
  out=docs/screenshots/raw/$lang; mkdir -p $out
  n=0
  for scene in $SCENES; do
    n=$((n+1))
    [[ -n ${ONLY:-} && " $ONLY " != *" $scene "* ]] && continue
    file=$out/0$n-$scene.png
    for try in 1 2 3; do
      if [[ $scene == clip ]]; then
        t 60 xcrun simctl terminate $DEV $BUNDLE >/dev/null 2>&1
        t 180 xcrun simctl launch --terminate-running-process $DEV $CLIP_BUNDLE \
          -AppleLanguages "($lang)" -AppleLocale $(locale_of $lang) >/dev/null 2>&1 || continue
      else
        t 60 xcrun simctl terminate $DEV $CLIP_BUNDLE >/dev/null 2>&1
        # 첫 실행 인사(LeeoKit 축하)는 끈다
        t 180 xcrun simctl launch --terminate-running-process $DEV $BUNDLE ${=$(args_of $scene)} -hasSeenOnboarding YES \
          -leeo.celebration.done "(welcome)" -AppleLanguages "($lang)" -AppleLocale $(locale_of $lang) >/dev/null 2>&1 || continue
      fi
      sleep ${WAIT:-8}
      tmp=${TMPDIR:-/tmp}/moa-shot-$$.png
      t 90 xcrun simctl io $DEV screenshot $tmp >/dev/null 2>&1 && mv -f $tmp $file && break
    done
    [[ -f $file ]] && echo "  $file" || echo "  ✗ $file"
  done
done
