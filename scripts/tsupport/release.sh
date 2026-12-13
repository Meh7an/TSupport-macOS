#!/bin/bash
set -euo pipefail

repository="Meh7an/TSupport-macOS"
feed_branch="appcast"
production_feed="https://raw.githubusercontent.com/$repository/$feed_branch/appcast.xml"
bundle_id="tech.mehran.tsupport"
root="$(cd "$(dirname "$0")/../.." && pwd)"
release_root="${TSUPPORT_RELEASE_DIR:-$root/build/tsupport-release}"
remote="${TSUPPORT_REMOTE:-tsupport}"
key_tool=(xcrun swift "$root/scripts/tsupport/sparkle-key.swift")
appcast_tool=(python3 -I "$root/scripts/tsupport/appcast.py")

usage() {
    printf '%s\n' \
        "usage: scripts/tsupport/release.sh prepare [--notes <file>] [--feed-url <url> --download-base <url>] [-- <build settings>]" \
        "       scripts/tsupport/release.sh publish <release folder> --confirm <tag> [--prerelease | --draft]" \
        "" \
        "prepare builds TSupport Release for arm64, checks it, zips and signs it, writes the signed appcast" \
        "and prints what publish would do. It changes nothing outside the release folder." \
        "--feed-url with --download-base makes a local test build: its feed and archive URLs point there," \
        "and publish refuses it." \
        "" \
        "TSUPPORT_SIGNING_XCCONFIG  local xcconfig: DEVELOPMENT_TEAM, signing identity, TSUPPORT_API_ID, TSUPPORT_API_HASH" \
        "TSUPPORT_RELEASE_DIR       where release folders go (default build/tsupport-release)" \
        "TSUPPORT_REMOTE            git remote of $repository (default tsupport)" >&2
    exit 2
}

fail() {
    printf 'error: %s\n' "$*" >&2
    exit 1
}

plist_value() {
    /usr/libexec/PlistBuddy -c "Print :$2" "$1" 2>/dev/null || true
}

release_value() {
    awk -F= -v key="$2" '$1 == key { sub(/^[^=]*=/, ""); print; exit }' "$1/release.env"
}

check_app() {
    local app="$1" feed_url="$2" public_key="$3"
    local info="$app/Contents/Info.plist"
    [ "$(plist_value "$info" CFBundleIdentifier)" = "$bundle_id" ] || fail "the bundle id is not $bundle_id"
    [ "$(plist_value "$info" CFBundleName)" = TSupport ] || fail "CFBundleName is not TSupport"
    [ "$(lipo -archs "$app/Contents/MacOS/TSupport")" = arm64 ] || fail "the executable is not arm64 only"
    [ "$(plist_value "$info" SUFeedURL)" = "$feed_url" ] || fail "SUFeedURL is not $feed_url"
    [ "$(plist_value "$info" SUPublicEDKey)" = "$public_key" ] || fail "SUPublicEDKey doesn't match the update key in the Keychain"
    [ "$(plist_value "$info" TelegramDisableUpdateChannel)" = true ] || fail "TelegramDisableUpdateChannel is not on"
    [ "$(plist_value "$info" TelegramDisableLoomUpdates)" = true ] || fail "TelegramDisableLoomUpdates is not on"
    case "$(plist_value "$info" TSupportApiId)" in
        ''|9|*[!0-9]*) fail "TSupportApiId is not this app's own api id; set TSUPPORT_API_ID" ;;
    esac
    [ "$(plist_value "$info" TSupportApiHash | tr -d '\n' | wc -c | tr -d ' ')" = 32 ] || fail "TSupportApiHash is not set; set TSUPPORT_API_HASH"
    local team
    team="$(plist_value "$info" TSupportTeamId)"
    [ -n "$team" ] || fail "TSupportTeamId is empty; set DEVELOPMENT_TEAM"
    codesign --verify --deep --strict "$app" || fail "the code signature is not valid"
    local entitlements
    entitlements="$(codesign -d --entitlements - --xml "$app" 2>/dev/null)"
    case "$entitlements" in
        *'$('*) fail "the entitlements have an unexpanded build setting" ;;
    esac
    case "$entitlements" in
        *"$team.$bundle_id<"*) ;;
        *) fail "the app group is not $team.$bundle_id" ;;
    esac
    local nested identifier
    for nested in "$app"/Contents/XPCServices/*.xpc "$app"/Contents/PlugIns/*.appex; do
        [ -d "$nested" ] || continue
        identifier="$(plist_value "$nested/Contents/Info.plist" CFBundleIdentifier)"
        case "$identifier" in
            "$bundle_id".*) ;;
            *) fail "${nested##*/} has bundle id $identifier" ;;
        esac
    done
}

prepare() {
    local notes="" feed_url="$production_feed" download_base="" test_mode=0
    while [ $# -gt 0 ]; do
        case "$1" in
            --notes) [ $# -ge 2 ] || usage; notes="$2"; shift 2 ;;
            --feed-url) [ $# -ge 2 ] || usage; feed_url="$2"; shift 2 ;;
            --download-base) [ $# -ge 2 ] || usage; download_base="${2%/}"; shift 2 ;;
            --) shift; break ;;
            *) usage ;;
        esac
    done
    if [ "$feed_url" != "$production_feed" ] || [ -n "$download_base" ]; then
        [ "$feed_url" != "$production_feed" ] && [ -n "$download_base" ] || fail "--feed-url and --download-base go together"
        test_mode=1
    fi
    local signing="${TSUPPORT_SIGNING_XCCONFIG:-}"
    [ -f "$signing" ] || fail "set TSUPPORT_SIGNING_XCCONFIG to the local signing xcconfig"
    signing="$(cd "$(dirname "$signing")" && pwd)/$(basename "$signing")"
    [ -z "$notes" ] || [ -f "$notes" ] || fail "no notes file at $notes"
    cd "$root"

    local commit changed public_key
    commit="$(git rev-parse HEAD)"
    changed="$(git status --porcelain --untracked-files=no | wc -l | tr -d ' ')"
    public_key="$("${key_tool[@]}" public)"
    mkdir -p "$release_root"
    local work
    work="$(mktemp -d "$release_root/prepare.XXXXXX")"
    printf '#include "%s"\n#include "%s"\n' "$root/buildbox/swift-optimization.xcconfig" "$signing" > "$work/release.xcconfig"

    local settings=(-workspace Telegram-Mac.xcworkspace -scheme Telegram -configuration Release
        -destination generic/platform=macOS -xcconfig "$work/release.xcconfig"
        -skipPackagePluginValidation -disableAutomaticPackageResolution
        ARCHS=arm64 ONLY_ACTIVE_ARCH=NO COMPILER_INDEX_STORE_ENABLE=NO
        'SWIFT_ACTIVE_COMPILATION_CONDITIONS=$(inherited) STABLE')
    if [ "$test_mode" = 1 ]; then
        settings+=("SFEED_URL=$feed_url")
    fi
    settings+=("$@")

    printf 'Building TSupport Release for arm64 at %s, log %s\n' "${commit:0:10}" "$work/xcodebuild.log"
    if ! xcodebuild "${settings[@]}" build > "$work/xcodebuild.log" 2>&1; then
        grep -E -A3 '(^|: )(fatal )?error: |^ld: [^w]|^Undefined symbols' "$work/xcodebuild.log" | head -100 || true
        tail -20 "$work/xcodebuild.log"
        fail "the build failed"
    fi
    local products app
    products="$(xcodebuild "${settings[@]}" -showBuildSettings 2>/dev/null | awk '
        /^Build settings for action build and target "?Telegram"?:/ { found = 1; next }
        /^Build settings for / { found = 0 }
        found && $1 == "TARGET_BUILD_DIR" { sub(/^[^=]*= /, ""); print; exit }')"
    app="$products/TSupport.app"
    [ -d "$app" ] || fail "no TSupport.app in $products"
    check_app "$app" "$feed_url" "$public_key"

    local info build version minimum latest=0
    info="$app/Contents/Info.plist"
    build="$(plist_value "$info" CFBundleVersion)"
    version="$(plist_value "$info" CFBundleShortVersionString)"
    minimum="$(plist_value "$info" LSMinimumSystemVersion)"
    if curl -fsSL "$feed_url" -o "$work/current-appcast.xml" 2>/dev/null; then
        latest="$("${appcast_tool[@]}" latest "$work/current-appcast.xml")"
    fi
    [ "$build" -gt "$latest" ] || fail "build $build is not newer than $latest in $feed_url; bump CFBundleVersion in Telegram-Mac/Info.plist and TelegramShare/Info.plist"

    local tag="v$version-$build" destination
    destination="$release_root/$tag"
    if [ "$test_mode" = 1 ]; then
        destination="$release_root/test-$tag"
    fi
    [ ! -e "$destination" ] || fail "$destination already exists"
    mv "$work" "$destination"
    work="$destination"

    local zip="TSupport-$version-$build-arm64.zip"
    ditto -c -k --sequesterRsrc --keepParent "$app" "$work/$zip"
    mkdir "$work/unzipped"
    ditto -x -k "$work/$zip" "$work/unzipped"
    codesign --verify --deep --strict "$work/unzipped/TSupport.app" || fail "the zipped app's signature is not valid"
    rm -rf "$work/unzipped"

    local length sha256 signature url
    length="$(stat -f %z "$work/$zip")"
    sha256="$(shasum -a 256 "$work/$zip" | awk '{print $1}')"
    signature="$("${key_tool[@]}" sign "$work/$zip")"
    "${key_tool[@]}" verify "$work/$zip" "$signature" "$public_key" > /dev/null
    if [ "$test_mode" = 1 ]; then
        url="$download_base/$zip"
    else
        url="https://github.com/$repository/releases/download/$tag/$zip"
    fi
    if [ -n "$notes" ]; then
        cp "$notes" "$work/notes.txt"
    else
        printf 'TSupport %s (%s)\n' "$version" "$build" > "$work/notes.txt"
    fi
    "${appcast_tool[@]}" item --build "$build" --version "$version" --url "$url" --length "$length" \
        --ed-signature "$signature" --minimum-system "$minimum" --notes "$work/notes.txt" > "$work/appcast.xml"
    "${key_tool[@]}" sign-feed "$work/appcast.xml"
    "${key_tool[@]}" verify-feed "$work/appcast.xml" "$public_key" > /dev/null

    printf '%s\n' "tag=$tag" "version=$version" "build=$build" "commit=$commit" "zip=$zip" "length=$length" \
        "sha256=$sha256" "url=$url" "feed=$feed_url" "test=$test_mode" > "$work/release.env"

    printf '\nTSupport %s (%s) is ready in %s\n' "$version" "$build" "$work"
    printf '  commit     %s' "$commit"
    if [ "$changed" != 0 ]; then
        printf ' (%s tracked files differ from it and are in this build)' "$changed"
    fi
    printf '\n  archive    %s, %s bytes, sha256 %s\n' "$zip" "$length" "$sha256"
    printf '  update key %s (archive and feed signatures verified)\n' "$public_key"
    printf '  feed item  %s, minimum macOS %s, newer than %s\n' "$url" "$minimum" "$latest"
    if [ "$test_mode" = 1 ]; then
        printf '\nLocal test build: copy %s and appcast.xml to %s and %s. Nothing here can be published.\n' "$zip" "$download_base" "$feed_url"
        return
    fi
    printf '\npublish would, each step only after this is approved:\n'
    printf '  1. create GitHub release %s on %s at %s with %s and notes.txt\n' "$tag" "$repository" "${commit:0:10}" "$zip"
    printf '  2. commit appcast.xml to branch %s and push it to %s, so installed TSupport builds update\n' "$feed_branch" "$remote"
    printf '  The commit must be on GitHub first.\n'
    printf '\n  scripts/tsupport/release.sh publish %s --confirm %s [--prerelease | --draft]\n' "$work" "$tag"
}

publish() {
    [ $# -ge 1 ] || usage
    local work="${1%/}" confirm="" flags=() draft=0
    shift
    while [ $# -gt 0 ]; do
        case "$1" in
            --confirm) [ $# -ge 2 ] || usage; confirm="$2"; shift 2 ;;
            --prerelease) flags+=(--prerelease); shift ;;
            --draft) flags+=(--draft); draft=1; shift ;;
            *) usage ;;
        esac
    done
    [ -f "$work/release.env" ] || fail "$work is not a prepared release folder"
    local tag version build commit zip length url test_mode
    tag="$(release_value "$work" tag)"
    version="$(release_value "$work" version)"
    build="$(release_value "$work" build)"
    commit="$(release_value "$work" commit)"
    zip="$(release_value "$work" zip)"
    length="$(release_value "$work" length)"
    url="$(release_value "$work" url)"
    test_mode="$(release_value "$work" test)"
    [ "$test_mode" = 0 ] || fail "$work is a local test build and is never published"
    [ "$confirm" = "$tag" ] || fail "pass --confirm $tag to publish $work"
    cd "$root"
    gh api "repos/$repository/commits/$commit" --silent || fail "commit $commit is not on GitHub; push it first"

    gh release create "$tag" "$work/$zip" --repo "$repository" --target "$commit" \
        --title "TSupport $version ($build)" --notes-file "$work/notes.txt" ${flags[@]+"${flags[@]}"}
    if [ "$draft" = 1 ]; then
        printf 'Draft release %s created; the feed is unchanged\n' "$tag"
        return
    fi
    local served
    served="$(curl -sIL "$url" | awk 'tolower($1) == "content-length:" { value = $2 } END { print value }' | tr -d '\r')"
    [ "$served" = "$length" ] || fail "$url serves $served bytes, expected $length; the feed was not changed"

    local parent="" blob tree feed_commit
    if git fetch --quiet "$remote" "$feed_branch" 2>/dev/null; then
        parent="$(git rev-parse FETCH_HEAD)"
    fi
    blob="$(git hash-object -w "$work/appcast.xml")"
    tree="$(printf '100644 blob %s\tappcast.xml\n' "$blob" | git mktree)"
    if [ -n "$parent" ]; then
        feed_commit="$(git commit-tree -S "$tree" -p "$parent" -m "Publish TSupport $version ($build)")"
    else
        feed_commit="$(git commit-tree -S "$tree" -m "Publish TSupport $version ($build)")"
    fi
    git push "$remote" "$feed_commit:refs/heads/$feed_branch"
    printf 'Published %s. %s can take up to 5 minutes to show it.\n' "$tag" "$production_feed"
}

case "${1:-}" in
    prepare) shift; prepare "$@" ;;
    publish) shift; publish "$@" ;;
    *) usage ;;
esac
