# Finishes a Veonar installation at the first login on the new system: the packages are there,
# veonar-setup asks the last questions. veonar-install puts this into /etc/profile.d;
# veonar-setup install removes it when it is done.
# Sourced by the login shell, so no `exit` and no `set -e` here.

veonar_first_login() {
    local answer
    case $- in *i*) ;; *) return 0 ;; esac
    case $(tty) in /dev/tty[1-9]) ;; *) return 0 ;; esac       # only at the computer itself
    [ "$(id -u)" -ge 1000 ] && command -v veonar-setup >/dev/null || return 0

    printf '\n  Welcome! One step is left: a few questions about optional groups and settings.\n\n'
    read -r -p '  Start now? [Y/n] ' answer
    case $answer in
        [Nn]*) printf '\n  Later: log in again, or run: veonar-setup install\n\n'; return 0 ;;
    esac

    printf '\n  Waiting for the network...\n'
    until nm-online -q -t 20; do
        read -r -p '  No connection. Press Enter to set one up, or type s to stop: ' answer || return 0
        case $answer in [Ss]*) return 0 ;; esac
        nmtui
    done

    if veonar-setup install; then
        read -r -p '  Veonar is installed. Restart into the desktop now? [Y/n] ' answer
        case $answer in
            [Nn]*) printf '\n  Restart when you are ready: systemctl reboot\n\n' ;;
            *) systemctl reboot ;;
        esac
    else
        printf '\n  It stopped, see the last messages above. It is safe to run again: veonar-setup install\n\n'
    fi
}
veonar_first_login
unset -f veonar_first_login
