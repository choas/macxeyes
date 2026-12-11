#!/bin/bash
# Builds, signs, notarizes and zips macxeyes, then writes the matching Homebrew cask.
# Publishes nothing. Results land in build/release/.
#
#   scripts/release.sh
#   NOTARIZE=0 scripts/release.sh      dry run without Apple, not for publishing
#
# Notarizing needs an App Store Connect API key, set in .env (never committed):
#   ASC_KEY_ID and ASC_ISSUER_ID
# The key file is expected in ~/.appstoreconnect/private_keys/AuthKey_<ASC_KEY_ID>.p8.
set -euo pipefail
cd "$(dirname "$0")/.."

VERSION=$(sed -n 's/.*MARKETING_VERSION: "\(.*\)"/\1/p' project.yml)
OUT=build/release
APP=$OUT/macxeyes.app
ZIP=$OUT/macxeyes-$VERSION.zip

# Reads one value from .env, so unrelated secrets in there stay out of the environment.
env_value() {
  [[ -f .env ]] || return 0
  sed -nE "s/^[[:space:]]*(export[[:space:]]+)?$1[[:space:]]*=[[:space:]]*//p" .env | tail -1 |
    sed -E "s/[[:space:]]+$//; s/^\"(.*)\"$/\1/; s/^'(.*)'$/\1/"
}

if [[ ${NOTARIZE:-1} == 1 ]]; then
  KEY_ID=$(env_value ASC_KEY_ID)
  ISSUER_ID=$(env_value ASC_ISSUER_ID)
  KEY_PATH=$HOME/.appstoreconnect/private_keys/AuthKey_$KEY_ID.p8
  if [[ -z $KEY_ID || -z $ISSUER_ID || ! -f $KEY_PATH ]]; then
    echo "Set ASC_KEY_ID and ASC_ISSUER_ID in .env and put the key file in ~/.appstoreconnect/private_keys, or use NOTARIZE=0." >&2
    exit 1
  fi
fi

echo "==> Building $VERSION"
xcodebuild -quiet -project macxeyes.xcodeproj -scheme macxeyes -configuration Release \
  -derivedDataPath build -destination 'generic/platform=macOS' build
mkdir -p "$OUT"
rm -rf "$APP" "$ZIP"
ditto build/Build/Products/Release/macxeyes.app "$APP"

echo "==> Signing"
# The identity comes from the keychain, so no team ID ends up in the repository.
codesign --force --options runtime --timestamp --sign "${SIGN_IDENTITY:-Developer ID Application}" "$APP"
codesign --verify --strict "$APP"

if [[ ${NOTARIZE:-1} == 1 ]]; then
  echo "==> Notarizing"
  ditto -c -k --keepParent "$APP" "$ZIP"
  xcrun notarytool submit "$ZIP" --key "$KEY_PATH" --key-id "$KEY_ID" --issuer "$ISSUER_ID" --wait
  xcrun stapler staple "$APP"
  spctl --assess --type execute --verbose "$APP"
  rm "$ZIP"
fi
ditto -c -k --keepParent "$APP" "$ZIP"

SHA=$(shasum -a 256 "$ZIP" | cut -d' ' -f1)
cat > "$OUT/macxeyes.rb" <<CASK
cask "macxeyes" do
  version "$VERSION"
  sha256 "$SHA"

  url "https://github.com/choas/macxeyes/releases/download/v#{version}/macxeyes-#{version}.zip"
  name "macxeyes"
  desc "Floating eyes that follow the cursor"
  homepage "https://github.com/choas/macxeyes"

  depends_on arch: :arm64
  depends_on macos: :sequoia

  app "macxeyes.app"

  uninstall quit: "net.choas.mac.macxeyes"

  zap trash: "~/Library/Preferences/net.choas.mac.macxeyes.plist"
end
CASK
echo "==> Done: $ZIP and $OUT/macxeyes.rb"
