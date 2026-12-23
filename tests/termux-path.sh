#!/bin/sh
# Host-only regression for the shell path selector; no device or root required.
set -eu
cd "$(dirname "$0")/.."
. ./src/asl/lib/termux.sh
saved_path=$PATH
export TERMUX__PREFIX='/fixture/Termux with space/usr/'
bin='/fixture/Termux with space/usr/bin'
check_path() {
    PATH=$1
    asl_termux_prepend_path
    if [ "$PATH" != "$2" ]; then
        printf 'Expected: %s\nActual:   %s\n' "$2" "$PATH" >&2
        exit 1
    fi
    asl_termux_prepend_path
    [ "$PATH" = "$2" ] || { printf 'Non-idempotent: %s\n' "$PATH" >&2; exit 1; }
    PATH=$saved_path
}
check_path '/system/bin:/vendor/bin' "$bin:/system/bin:/vendor/bin"
check_path "/system/bin:$bin:/vendor/bin" "$bin:/system/bin:/vendor/bin"
check_path "$bin:/system/bin:$bin:/vendor/bin:$bin" "$bin:/system/bin:/vendor/bin"
check_path "$bin" "$bin"
check_path '' "$bin"
check_path ":/system/bin:$bin:" "$bin::/system/bin:"
check_path "/system/bin:$bin-extra:/a path" "$bin:/system/bin:$bin-extra:/a path"
# Prove actual command lookup selects the GNU-compatible dependency, not toybox.
fixture=$(mktemp -d)
trap 'rm -rf -- "$fixture"' EXIT HUP INT TERM
mkdir -p "$fixture/android" "$fixture/termux/bin"
for d in "$fixture/android" "$fixture/termux/bin"; do
    printf '#!/bin/sh\nexit 0\n' > "$d/file"
    chmod +x "$d/file"
done
export TERMUX__PREFIX="$fixture/termux"
PATH="$fixture/android:$fixture/termux/bin:$saved_path"
asl_termux_prepend_path
[ "$(command -v file)" = "$fixture/termux/bin/file" ]
PATH=$saved_path
printf 'termux-path: 7 path cases + dependency lookup passed\n'
