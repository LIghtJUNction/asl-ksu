#!/system/bin/sh
# shellcheck shell=sh

# Keep the Termux integration local to ASL.  The module is also used with
# older kamfw revisions, so this file must not depend on newer framework APIs.

asl_termux_prefix() {
    _asl_termux_prefix=${TERMUX__PREFIX:-/data/data/com.termux/files/usr}
    printf '%s\n' "${_asl_termux_prefix%/}"
    unset _asl_termux_prefix
}

asl_termux_home() {
    _asl_termux_home=${TERMUX__HOME:-/data/data/com.termux/files/home}
    printf '%s\n' "${_asl_termux_home%/}"
    unset _asl_termux_home
}

asl_termux_bin() {
    printf '%s/bin\n' "$(asl_termux_prefix)"
}

# Termux supplies the GNU-compatible dependency tools used by rurima.  Put its
# bin directory ahead of Android's toybox paths, while leaving the caller's
# remaining PATH intact.
asl_termux_prepend_path() {
    _asl_termux_bin=$(asl_termux_bin)
    _asl_path=${PATH:-}

    _asl_new_path=$_asl_termux_bin
    # kamfw or tsu may already have appended the Termux bin to PATH. Move
    # every exact occurrence to the front instead of leaving toybox first.
    if [ -n "$_asl_path" ]; then
        while :; do
            case "$_asl_path" in
                *:*)
                    _asl_part=${_asl_path%%:*}
                    _asl_path=${_asl_path#*:}
                    _asl_more=1
                    ;;
                *)
                    _asl_part=$_asl_path
                    _asl_more=0
                    ;;
            esac
            if [ "$_asl_part" != "$_asl_termux_bin" ]; then
                _asl_new_path="$_asl_new_path:$_asl_part"
            fi
            [ "$_asl_more" = 1 ] || break
        done
    fi

    export PATH="$_asl_new_path"
    unset _asl_termux_bin _asl_path _asl_part _asl_more _asl_new_path
}

asl_termux_entry_target() {
    _asl_module_dir=${1:-${MODDIR:-/data/adb/modules/asl}}

    # KSU exposes module system/bin entries through this stable root path.  It
    # is the best target for tsu, whose PATH does not always include the
    # module's Android system overlay.  The other paths keep Magisk/APatch and
    # installation-time environments working as well.
    for _asl_candidate in \
        /data/adb/ksu/bin/rurima \
        /system/bin/rurima \
        "${_asl_module_dir%/}/system/bin/rurima"; do
        if [ -e "$_asl_candidate" ] || [ -L "$_asl_candidate" ]; then
            printf '%s\n' "$_asl_candidate"
            unset _asl_module_dir _asl_candidate
            return 0
        fi
    done

    unset _asl_module_dir _asl_candidate
    return 1
}

asl_termux_managed_entry() {
    _asl_managed_entry=$1
    _asl_managed_module_dir=${2:-${MODDIR:-/data/adb/modules/asl}}
    [ -L "$_asl_managed_entry" ] || {
        unset _asl_managed_entry _asl_managed_module_dir
        return 1
    }

    _asl_managed_target=$(readlink "$_asl_managed_entry" 2>/dev/null) || {
        unset _asl_managed_entry _asl_managed_module_dir _asl_managed_target
        return 1
    }

    case "$_asl_managed_target" in
        /data/adb/ksu/bin/rurima|/system/bin/rurima|"${_asl_managed_module_dir%/}/system/bin/rurima"|*/asl/system/bin/rurima)
            unset _asl_managed_entry _asl_managed_module_dir _asl_managed_target
            return 0
            ;;
        *)
            unset _asl_managed_entry _asl_managed_module_dir _asl_managed_target
            return 1
            ;;
    esac
}

asl_termux_install_entrypoint() {
    _asl_module_dir=${1:-${MODDIR:-/data/adb/modules/asl}}
    _asl_termux_bin=$(asl_termux_bin)
    _asl_entry="$_asl_termux_bin/rurima"

    # Termux is a required dependency, but keep this helper safe when it is
    # called during an early boot phase before its prefix is mounted.
    if [ ! -d "$_asl_termux_bin" ]; then
        unset _asl_module_dir _asl_termux_bin _asl_entry
        return 0
    fi

    _asl_target=$(asl_termux_entry_target "$_asl_module_dir") || {
        unset _asl_module_dir _asl_termux_bin _asl_entry _asl_target
        return 1
    }

    if [ -L "$_asl_entry" ]; then
        if ! asl_termux_managed_entry "$_asl_entry" "$_asl_module_dir"; then
            # Never replace a user or package supplied command.
            unset _asl_module_dir _asl_termux_bin _asl_entry _asl_target
            return 0
        fi

        _asl_current=$(readlink "$_asl_entry" 2>/dev/null || true)
        if [ "$_asl_current" = "$_asl_target" ]; then
            unset _asl_module_dir _asl_termux_bin _asl_entry _asl_target _asl_current
            return 0
        fi
        rm -f "$_asl_entry" || {
            unset _asl_module_dir _asl_termux_bin _asl_entry _asl_target _asl_current
            return 1
        }
        unset _asl_current
    elif [ -e "$_asl_entry" ]; then
        # Never replace a real file owned by Termux or the user.
        unset _asl_module_dir _asl_termux_bin _asl_entry _asl_target
        return 0
    fi

    ln -s "$_asl_target" "$_asl_entry"
    _asl_status=$?
    unset _asl_module_dir _asl_termux_bin _asl_entry _asl_target
    return $_asl_status
}

asl_termux_remove_entrypoint() {
    _asl_module_dir=${1:-${MODDIR:-/data/adb/modules/asl}}
    _asl_entry="$(asl_termux_bin)/rurima"

    if [ -L "$_asl_entry" ] && asl_termux_managed_entry "$_asl_entry" "$_asl_module_dir"; then
        rm -f "$_asl_entry"
        _asl_status=$?
    else
        _asl_status=0
    fi

    unset _asl_module_dir _asl_entry
    return $_asl_status
}
