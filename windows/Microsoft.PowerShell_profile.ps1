if ($env:PSMUX_SESSION) {
    function ho {
        psmux split-window -h -c (Get-Location).ProviderPath -- cmd.exe /C hunk.cmd open
    }

    function hd {
        psmux split-window -h -c (Get-Location).ProviderPath -- cmd.exe /C hunk.cmd diff
    }

    function hs {
        psmux split-window -h -c (Get-Location).ProviderPath -- cmd.exe /C hunk.cmd diff --staged
    }
}
