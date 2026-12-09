#!/bin/sh
set -eu

browser=$1
shift

usage() {
    printf 'Usage: sh install-%s.sh [BROWSER_DIRECTORY_OR_MACOS_APP]\n' "$browser"
}

fail() {
    printf '%s\n' "$*" >&2
    exit 1
}

case ${1:-} in
    -h|--help) usage; exit 0 ;;
esac
[ "$#" -le 1 ] || { usage >&2; exit 2; }
os=$(uname -s)
case $os in
    Linux|Darwin) ;;
    *) fail "Use this installer on Linux or macOS. On Windows, use install-$browser.ps1." ;;
esac

case $browser in
    firefox) executables='firefox firefox-esr'; names='firefox firefox-esr' ;;
    librewolf) executables='librewolf LibreWolf'; names='librewolf' ;;
    zen) executables='zen zen-bin zen-browser Zen'; names='zen zen-browser zen-browser-bin zen-twilight' ;;
    *) fail "Unknown browser: $browser" ;;
esac

browser_directory() (
    candidate=$1
    if [ -d "$candidate/Contents/Resources" ]; then
        candidate=$candidate/Contents/Resources
    fi
    [ -d "$candidate" ] || exit 1
    CDPATH='' cd -P -- "$candidate" || exit 1
    [ -f omni.ja ] || exit 1
    for executable in $executables; do
        if [ -f "$executable" ] || { [ "$os" = Darwin ] && [ -f "../MacOS/$executable" ]; }; then
            pwd -P
            exit
        fi
    done
    exit 1
)

root=''
consider() {
    if candidate=$(browser_directory "$1"); then
        if [ -n "$root" ] && [ "$root" != "$candidate" ]; then
            fail "Multiple browsers found ($root and $candidate). Pass a browser directory explicitly."
        fi
        root=$candidate
    fi
}

find_mac_bundles() {
    location=$1
    case $browser in
        firefox) set -- Firefox 'Firefox Developer Edition' 'Firefox Nightly' ;;
        librewolf) set -- LibreWolf ;;
        zen) set -- Zen 'Zen Browser' 'Zen Twilight' 'Zen Browser Twilight' ;;
    esac
    for app in "$@"; do consider "$location/$app.app"; done
}

if [ "$#" -eq 1 ]; then
    root=$(browser_directory "$1") || fail "Not a supported $browser installation: $1"
elif [ "$os" = Darwin ]; then
    for location in /Applications "${HOME:?}/Applications"; do
        find_mac_bundles "$location"
    done
else
    if [ "$browser" = zen ] && [ -n "${HOME:-}" ]; then
        consider "$HOME/.tarball-installations/zen"
    fi
    for location in /usr/lib /usr/lib64 /usr/local/lib /usr/share /opt; do
        for name in $names; do
            consider "$location/$name"
        done
    done
    for name in $names; do
        if executable=$(command -v "$name") && executable=$(readlink -f "$executable" 2>/dev/null); then
            consider "$(dirname -- "$executable")"
        fi
    done
fi
[ -n "$root" ] || fail "Browser not found. Pass the directory of a writable $browser installation."
case "$root/" in
    /snap/*|/var/lib/flatpak/*|*/.local/share/flatpak/*|/nix/store/*)
        fail "This packaged installation is managed or read-only: $root" ;;
esac

project=$(CDPATH='' cd -P -- "$(dirname -- "$0")/.." && pwd -P)
prefs_dir=$root/defaults/pref
prefs_physical=$prefs_dir
if [ -d "$prefs_dir" ]; then
    prefs_physical=$(CDPATH='' cd -P -- "$prefs_dir" && pwd -P)
fi
cfg_name=middle-click-unload.cfg
pref_name=middle-click-unload.js
cfg_target=$root/$cfg_name
pref_target=$prefs_dir/$pref_name
if [ "$browser" = librewolf ]; then
    [ -f "$root/librewolf.cfg" ] || fail "LibreWolf configuration is missing from $root."
fi

check_prefs() {
    [ -d "$1" ] || return 0
    scan_dir=$(CDPATH='' cd -P -- "$1" && pwd -P)
    quote="[\"']"
    pattern="^[[:blank:]]*(pref|sticky_pref|lockPref|defaultPref)[[:space:]]*\([[:space:]]*${quote}(general\.config\.(filename|sandbox_enabled)|autoadmin\.global_config_url)${quote}"
    stock_pattern="general\.config\.(filename${quote}[[:space:]]*,[[:space:]]*${quote}librewolf\.cfg${quote}|sandbox_enabled${quote}[[:space:]]*,[[:space:]]*true[[:space:]]*\))"
    for pref_file in "$scan_dir"/*.js; do
        [ -f "$pref_file" ] || continue
        [ "$pref_file" != "$prefs_physical/$pref_name" ] || continue
        if declarations=$(grep -E "$pattern" "$pref_file"); then
            if [ "$browser" = librewolf ] && ! printf '%s\n' "$declarations" | grep -Eqv "$stock_pattern"; then
                continue
            fi
            fail "Existing AutoConfig settings were found in $pref_file."
        else
            result=$?
            [ "$result" -eq 1 ] || fail "Could not inspect $pref_file."
        fi
    done
}

check_prefs "$prefs_dir"
check_prefs "$root/defaults/preferences"
check_prefs "$root/browser/defaults/preferences"
if [ "$os" = Linux ]; then
    for name in $names; do
        check_prefs "/etc/$name/defaults/pref"
        check_prefs "/etc/$name/pref"
    done
fi

for file in "$project/autoconfig/$cfg_name" "$project/autoconfig/$pref_name"; do
    [ -f "$file" ] || fail "Missing package file: $file"
    [ "$(head -c 2 "$file")" = // ] || fail "Missing leading comment in $file."
    if LC_ALL=C grep -q "$(printf '\r')" "$file"; then
        fail "AutoConfig files require LF line endings: $file"
    fi
done
for file in "$cfg_target" "$pref_target"; do
    if [ -L "$file" ] || { [ -e "$file" ] && [ ! -f "$file" ]; }; then
        fail "Destination is not a regular file: $file"
    fi
done

cfg_changed=true
pref_changed=true
if cmp -s "$project/autoconfig/$cfg_name" "$cfg_target"; then cfg_changed=false; fi
if cmp -s "$project/autoconfig/$pref_name" "$pref_target"; then pref_changed=false; fi
if [ "$cfg_changed" = false ] && [ "$pref_changed" = false ]; then
    printf 'Already installed in %s.\n' "$root"
    exit 0
fi

[ -w "$root" ] || fail "Cannot write to $root. Run as the installation owner or with sudo."
mkdir -p "$prefs_dir" || fail "Cannot create $prefs_dir. Run as the installation owner or with sudo."
[ -w "$prefs_dir" ] || fail "Cannot write to $prefs_dir. Run as the installation owner or with sudo."

cfg_stage=''
pref_stage=''
backup=''
cfg_applied=false
pref_applied=false

rollback_file() {
    if [ -n "$backup" ] && [ -f "$backup/$1" ]; then
        cp -p "$backup/$1" "$2"
    else
        rm -f "$2"
    fi
}

cleanup() {
    result=$1
    trap - 0
    if [ "$result" -ne 0 ]; then
        if [ "$pref_applied" = true ]; then rollback_file "$pref_name" "$pref_target"; fi
        if [ "$cfg_applied" = true ]; then rollback_file "$cfg_name" "$cfg_target"; fi
    fi
    if [ -n "$cfg_stage" ]; then rm -f "$cfg_stage"; fi
    if [ -n "$pref_stage" ]; then rm -f "$pref_stage"; fi
    exit "$result"
}
trap 'cleanup $?' 0
trap 'exit 1' HUP INT TERM

if { [ "$cfg_changed" = true ] && [ -f "$cfg_target" ]; } || { [ "$pref_changed" = true ] && [ -f "$pref_target" ]; }; then
    backup=$(mktemp -d "$root/two-step-tab-unloader.backup.XXXXXX")
    if [ "$cfg_changed" = true ] && [ -f "$cfg_target" ]; then cp -p "$cfg_target" "$backup/$cfg_name"; fi
    if [ "$pref_changed" = true ] && [ -f "$pref_target" ]; then cp -p "$pref_target" "$backup/$pref_name"; fi
fi
if [ "$cfg_changed" = true ]; then
    cfg_stage=$(mktemp "$root/.two-step-tab-unloader.XXXXXX")
    install -m 0644 "$project/autoconfig/$cfg_name" "$cfg_stage"
fi
if [ "$pref_changed" = true ]; then
    pref_stage=$(mktemp "$prefs_dir/.two-step-tab-unloader.XXXXXX")
    install -m 0644 "$project/autoconfig/$pref_name" "$pref_stage"
fi

if [ "$cfg_changed" = true ]; then
    mv -f "$cfg_stage" "$cfg_target"
    cfg_applied=true
fi
if [ "$pref_changed" = true ]; then
    mv -f "$pref_stage" "$pref_target"
    pref_applied=true
fi

printf 'Installed in %s. Restart the browser to apply it.\n' "$root"
if [ -n "$backup" ]; then printf 'Backup: %s\n' "$backup"; fi
