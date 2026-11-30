#!/usr/bin/env bash
# CI(맥)에서 flutter create 로 만든 ios 폴더에 이 앱에 필요한 설정을 넣는다.
#  - 앱 이름, 카메라 권한 문구(QR 찍기), fivechat:// 링크, 카카오 로그인 복귀 주소
#  - 최소 iOS 15.5 (구글 ML Kit 번역이 요구)
# 사용: bash ios-setup.sh <카카오 네이티브 앱 키(없으면 빈 값)>
set -euo pipefail
KAKAO_KEY="${1:-}"
PLIST=ios/Runner/Info.plist
PB=/usr/libexec/PlistBuddy

set_str() { $PB -c "Delete :$1" "$PLIST" 2>/dev/null || true; $PB -c "Add :$1 string $2" "$PLIST"; }

set_str CFBundleDisplayName "5분 채팅"
set_str NSCameraUsageDescription "상대의 QR을 찍어 대화방을 열 때 카메라를 써요."
$PB -c "Delete :FlutterDeepLinkingEnabled" "$PLIST" 2>/dev/null || true
$PB -c "Add :FlutterDeepLinkingEnabled bool false" "$PLIST"
$PB -c "Delete :ITSAppUsesNonExemptEncryption" "$PLIST" 2>/dev/null || true
$PB -c "Add :ITSAppUsesNonExemptEncryption bool false" "$PLIST"

# 앱을 여는 주소: fivechat://join/... , kakao{키}://oauth
$PB -c "Delete :CFBundleURLTypes" "$PLIST" 2>/dev/null || true
$PB -c "Add :CFBundleURLTypes array" "$PLIST"
$PB -c "Add :CFBundleURLTypes:0 dict" "$PLIST"
$PB -c "Add :CFBundleURLTypes:0:CFBundleURLSchemes array" "$PLIST"
$PB -c "Add :CFBundleURLTypes:0:CFBundleURLSchemes:0 string fivechat" "$PLIST"
if [ -n "$KAKAO_KEY" ]; then
  $PB -c "Add :CFBundleURLTypes:0:CFBundleURLSchemes:1 string kakao${KAKAO_KEY}" "$PLIST"
fi

# 카카오톡 설치 여부 확인·카카오톡으로 로그인
$PB -c "Delete :LSApplicationQueriesSchemes" "$PLIST" 2>/dev/null || true
$PB -c "Add :LSApplicationQueriesSchemes array" "$PLIST"
i=0
for s in kakaokompassauth kakaolink kakaoplus kakaotalk; do
  $PB -c "Add :LSApplicationQueriesSchemes:$i string $s" "$PLIST"
  i=$((i + 1))
done

# 최소 iOS 버전
sed -i '' "s/IPHONEOS_DEPLOYMENT_TARGET = [0-9.]*;/IPHONEOS_DEPLOYMENT_TARGET = 15.5;/g" ios/Runner.xcodeproj/project.pbxproj
# Podfile 은 보통 첫 빌드 때 생기므로, 없으면 Flutter 기본 Podfile 을 미리 복사해 최소 버전을 넣어 둔다
if [ ! -f ios/Podfile ]; then
  FLUTTER_ROOT="$(cd "$(dirname "$(command -v flutter)")/.." && pwd)"
  cp "$FLUTTER_ROOT/packages/flutter_tools/templates/cocoapods/Podfile-ios" ios/Podfile
fi
sed -i '' "s/^# *platform :ios.*/platform :ios, '15.5'/" ios/Podfile
grep -q "^platform :ios" ios/Podfile || { printf "platform :ios, '15.5'\n" | cat - ios/Podfile > ios/Podfile.tmp && mv ios/Podfile.tmp ios/Podfile; }
echo "--- Podfile"
head -5 ios/Podfile

echo "--- Info.plist"
$PB -c "Print" "$PLIST" | head -60
