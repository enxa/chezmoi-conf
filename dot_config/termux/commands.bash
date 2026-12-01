alias trs='termux-reload-settings'
alias utrs='chezmoi update && trs'

op() {
    ssh -t win 'powershell.exe -NoLogo -NoExit -Command "psmux new -A -s WIN"'
}

paseo() {
    local remote='C:\Users\xaido\bin\paseo.cmd'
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
