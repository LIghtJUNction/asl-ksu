# shellcheck shell=ash

MODDIR=${0%/*}
[ -f "$MODDIR/lib/kamfw/.kamfwrc" ] && . "$MODDIR/lib/kamfw/.kamfwrc" || abort '! File "kamfw/.kamfwrc" does not exist!'
import __runtime__

# Bridge Android's root shell with the tools installed by Termux.
TERMUX_PREFIX=/data/data/com.termux/files/usr
if [ -d "$TERMUX_PREFIX/bin" ]; then
    case ":${PATH:-}:" in
        *":$TERMUX_PREFIX/bin:"*) ;;
        *) PATH="$TERMUX_PREFIX/bin${PATH:+:$PATH}"; export PATH ;;
    esac

    # Make `tsu; rurima ...` resolve the module entry point as well.
    if [ -x "$MODDIR/.local/bin/rurima" ]; then
        ln -sf "$MODDIR/.local/bin/rurima" "$TERMUX_PREFIX/bin/rurima" 2>/dev/null || true
    fi
fi

rurima

dep
