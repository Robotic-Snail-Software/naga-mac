#!/bin/sh
# Makes a signed, notarized ZIP in dist/ for a GitHub release: ./release.sh 0.1.0
# Needs a "Developer ID Application" certificate and a notarytool profile in the keychain
# (NOTARY_PROFILE, default naga-mac). Publishes nothing; DRAFT=1 also makes a draft GitHub release.
set -eu
cd "$(dirname "$0")"
fail() { echo "$1" >&2; exit 1; }

version="${1:-}"
echo "$version" | grep -Eq '^[0-9]+\.[0-9]+\.[0-9]+$' || fail "Usage: ./release.sh <major.minor.patch>"
tag="v$version"
profile="${NOTARY_PROFILE:-naga-mac}"
identity="${SIGN_IDENTITY:-Developer ID Application}"
case "$identity" in "Developer ID Application"*) ;; *) fail "SIGN_IDENTITY must be a Developer ID Application certificate." ;; esac
security find-identity -v -p codesigning | grep -qF "$identity" || fail "No \"$identity\" certificate in the keychain."
[ -z "$(git status --porcelain)" ] || fail "Commit or stash your changes first."
[ "$(git branch --show-current)" = main ] || fail "Releases are made from main."
git fetch -q origin main
[ "$(git rev-parse HEAD)" = "$(git rev-parse origin/main)" ] || fail "Push main first."
[ -z "$(git ls-remote --tags origin "refs/tags/$tag")" ] || fail "Tag $tag already exists."

swift test
OUT=dist VERSION="$version" BUILD_NUMBER="$(git rev-list --count HEAD)" UNIVERSAL=1 SIGN_IDENTITY="$identity" ./build-app.sh
app="dist/Configurator for the Razer Naga.app"
zip="dist/Configurator-for-the-Razer-Naga-$version.zip"
archs=" $(lipo -archs "$app/Contents/MacOS/NagaApp") "
for arch in arm64 x86_64; do
    case "$archs" in *" $arch "*) ;; *) fail "The app is missing $arch." ;; esac
done

rm -f "$zip"
ditto -c -k --keepParent "$app" "$zip"
xcrun notarytool submit "$zip" --keychain-profile "$profile" --wait
xcrun stapler staple "$app"
spctl --assess --type execute --verbose "$app"
rm -f "$zip"
ditto -c -k --keepParent "$app" "$zip"
shasum -a 256 "$zip"

[ "${DRAFT:-0}" = 1 ] || exit 0
gh release create "$tag" "$zip" --draft --title "$version" --target "$(git rev-parse HEAD)" \
    --notes "SHA-256: $(shasum -a 256 "$zip" | cut -d' ' -f1)"
