#!/bin/bash
set -e

echo "=== BdsThue v2.3.0 - Build iOS IPA on macOS ==="

if ! command -v flutter &> /dev/null; then
  echo "[LỖI] Chưa cài Flutter SDK trên máy Mac. Cài tại: https://docs.flutter.dev/get-started/install/macos"
  exit 1
fi

if ! command -v pod &> /dev/null; then
  echo "[LỖI] Chưa cài CocoaPods. Chạy lệnh: sudo gem install cocoapods (hoặc brew install cocoapods)"
  exit 1
fi

echo "1. Cài đặt thư viện Flutter..."
flutter pub get

echo "2. Cài đặt iOS CocoaPods..."
cd ios
pod install
cd ..

echo ""
echo "Chọn chế độ build:"
echo "  1) Build IPA chính thức (đã cấu hình Apple Developer Team trong Xcode)"
echo "  2) Build IPA không cần ký (unsigned - dùng Sideloadly/AltStore để cài thử lên iPhone)"
read -p "Nhập lựa chọn [1/2] (mặc định 1): " MODE

if [ "$MODE" = "2" ]; then
  echo "3. Đang build iOS Release (unsigned)..."
  flutter build ios --release --no-codesign
  rm -rf build/ipa
  mkdir -p build/ipa/Payload
  cp -r build/ios/iphoneos/Runner.app build/ipa/Payload/
  (cd build/ipa && zip -r -9 BdsThue-v2.3.0-unsigned.ipa Payload)
  echo ""
  echo "HOÀN TẤT! File IPA tại: $(pwd)/build/ipa/BdsThue-v2.3.0-unsigned.ipa"
else
  echo "3. Đang build iOS IPA chính thức (signed)..."
  flutter build ipa --release
  echo ""
  echo "HOÀN TẤT! File IPA nằm trong thư mục: $(pwd)/build/ios/ipa/"
fi
