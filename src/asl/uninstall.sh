# shellcheck shell=ash
MODDIR=${0%/*}
[ -f "$MODDIR/lib/termux.sh" ] && {
    # shellcheck source=lib/termux.sh
    # shellcheck disable=SC1091
    . "$MODDIR/lib/termux.sh"
    asl_termux_remove_entrypoint "$MODDIR"
}
[ -f "$MODDIR/lib/kamfw/.kamfwrc" ] && . "$MODDIR/lib/kamfw/.kamfwrc" || abort '! File "kamfw/.kamfwrc" does not exist!'
import __uninstall__ # Don't remove this line
