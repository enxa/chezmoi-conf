alias trs='termux-reload-settings'
alias utrs='chezmoi update && trs'

op() {
    ssh -t win 'powershell.exe -NoLogo -NoExit -Command "psmux new -A -s WIN"'
}

uuyc() {
    ssh -T win uuyc
}

fwd() {
    if (( $# < 1 || $# > 2 )); then
        printf '%s\n' 'Usage: fwd <local-port> [remote-port]' >&2
        return 2
    fi

    local local_port=$1 remote_port=${2-$1} port
    for port in "$local_port" "$remote_port"; do
        if [[ ! $port =~ ^[0-9]{1,5}$ ]] || (( 10#$port < 1 || 10#$port > 65535 )); then
            printf 'Invalid TCP port: %s (expected 1-65535)\n' "$port" >&2
            return 2
        fi
    done

    ssh -N -o ExitOnForwardFailure=yes -L "127.0.0.1:$((10#$local_port)):127.0.0.1:$((10#$remote_port))" win
}

paseo() {
    local remote=paseo
    local tty=-T arg trailing
    if [[ $# -eq 0 ]]; then
        set -- --help
    fi
    if [[ -t 0 && -t 1 ]]; then
        tty=-t
    fi

    # SSH sends one command string; quote each argument for Windows cmd.exe.
    for arg; do
        case "$arg" in
            *[\"%!]*|*$'\r'*|*$'\n'*)
                printf '%s\n' 'Paseo argument contains a character that cannot be forwarded safely. Run the command after ssh win instead.' >&2
                return 2
                ;;
        esac
        trailing=${arg##*[!\\]}
        remote+=" \"$arg$trailing\""
    done
    ssh "$tty" win "$remote"
}
