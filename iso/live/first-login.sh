# Finishes a Veonar installation at the first login on the new system.
# veonar-install puts this into /etc/profile.d; install.sh removes it after a full run.
# Sourced by the login shell, so no `exit` and no `set -e` here.

veonar_first_login() {
    local answer
    case $- in *i*) ;; *) return 0 ;; esac
    case $(tty) in /dev/tty[1-9]) ;; *) return 0 ;; esac       # only at the computer itself
    [ "$(id -u)" -ge 1000 ] && [ -x "$HOME/veonar/install.sh" ] || return 0

    printf '\n  Welcome! One step is left: installing the Veonar desktop.\n'
    printf '  It downloads several GB and asks a few questions on the way.\n\n'
    read -r -p '  Start now? [Y/n] ' answer
    case $answer in
        [Nn]*) printf '\n  Later: log in again, or run ~/veonar/install.sh\n\n'; return 0 ;;
    esac

    printf '\n  Waiting for the network...\n'
    until nm-online -q -t 20; do
        read -r -p '  No connection. Press Enter to set one up, or type s to stop: ' answer || return 0
        case $answer in [Ss]*) return 0 ;; esac
        nmtui
    done

    if "$HOME/veonar/install.sh"; then
        read -r -p '  Veonar is installed. Restart into the desktop now? [Y/n] ' answer
        case $answer in
            [Nn]*) printf '\n  Restart when you are ready: systemctl reboot\n\n' ;;
            *) systemctl reboot ;;
        esac
    else
        printf '\n  The installation stopped, see the last messages above. It is safe to run again:\n'
        printf '  ~/veonar/install.sh\n\n'
    fi
}
veonar_first_login
unset -f veonar_first_login
