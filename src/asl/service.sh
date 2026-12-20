#!/system/bin/sh
# Repair the Termux entrypoint if Termux was reinstalled or its bin directory
# was recreated after ASL was installed.

MODDIR=${0%/*}
if [ -f "$MODDIR/lib/termux.sh" ]; then
    # shellcheck source=lib/termux.sh
    # shellcheck disable=SC1091
    . "$MODDIR/lib/termux.sh"
    asl_termux_install_entrypoint "$MODDIR"
fi
