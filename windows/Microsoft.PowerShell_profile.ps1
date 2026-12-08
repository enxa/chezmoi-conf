# psmux can split an existing session even when this shell was started outside it.
if (Get-Command psmux.exe -CommandType Application -ErrorAction SilentlyContinue) {
    function Invoke-HunkSplit {
        param(
            [string[]]$HunkCommand,
            [object[]]$HunkArguments,
            [System.Management.Automation.InvocationInfo]$HunkInvocation
        )

        # PowerShell binds away an unquoted -- in functions. Recover it from the call site.
        $hunkValues = $HunkArguments
        $hunkSite = (Get-PSCallStack)[2].Position
        if ($hunkSite.Text) {
            $hunkAst = [System.Management.Automation.Language.Parser]::ParseInput($hunkSite.Text, [ref]$null, [ref]$null)
            $hunkLine = $HunkInvocation.ScriptLineNumber - $hunkSite.StartLineNumber + 1
            $hunkColumn = $HunkInvocation.OffsetInLine
            if ($hunkLine -eq 1) { $hunkColumn -= $hunkSite.StartColumnNumber - 1 }
            $hunkCall = $hunkAst.Find({
                param($node)
                $node -is [System.Management.Automation.Language.CommandAst] -and
                    $node.Extent.StartLineNumber -eq $hunkLine -and $node.Extent.StartColumnNumber -eq $hunkColumn
            }, $true)
            if ($hunkCall) {
                $hunkForwarded = [Collections.Generic.List[object]]::new()
                $hunkIndex = 0
                foreach ($hunkElement in ($hunkCall.CommandElements | Select-Object -Skip 1)) {
                    $hunkCount = 1
                    if ($hunkElement -is [System.Management.Automation.Language.CommandParameterAst]) {
                        if ($hunkElement.ParameterName -eq '-') {
                            $hunkForwarded.Add('--')
                            continue
                        }
                        if ($hunkElement.Argument) { $hunkCount = 2 }
                    } elseif ($hunkElement -is [System.Management.Automation.Language.VariableExpressionAst] -and $hunkElement.Splatted) {
                        $hunkSplat = $ExecutionContext.SessionState.PSVariable.GetValue($hunkElement.VariablePath.UserPath)
                        if ($hunkSplat -is [Collections.IDictionary]) { $hunkCount = 2 * $hunkSplat.Count }
                        elseif ($hunkSplat -is [Collections.IEnumerable] -and $hunkSplat -isnot [string]) { $hunkCount = @($hunkSplat).Count }
                    }
                    if ($hunkIndex + $hunkCount -gt $HunkArguments.Count) { break }
                    if ($hunkElement -is [System.Management.Automation.Language.ArrayLiteralAst]) {
                        $hunkForwarded.Add(($HunkArguments[$hunkIndex] -join ','))
                        $hunkIndex++
                    } else {
                        for ($i = 0; $i -lt $hunkCount; $i++) {
                            $hunkForwarded.Add($HunkArguments[$hunkIndex++])
                        }
                    }
                }
                if ($hunkIndex -eq $HunkArguments.Count) { $hunkValues = $hunkForwarded.ToArray() }
            }
        }

        $hunkShim = (Get-Command hunk.cmd -CommandType Application -ErrorAction Stop).Source
        $hunkEntry = Join-Path (Split-Path -Parent $hunkShim) 'node_modules\hunkdiff\bin\hunk.cjs'
        if (-not (Test-Path -LiteralPath $hunkEntry -PathType Leaf)) {
            throw "Could not find the Hunk npm launcher: $hunkEntry"
        }
        $hunkArgv = @(
            $hunkEntry
            $HunkCommand
            foreach ($value in $hunkValues) {
                foreach ($item in $value) {
                    if ($null -ne $item) { [string]$item }
                }
            }
        )

        # Carry argv as data so psmux and the pane's shell cannot reparse paths or options.
        $hunkJson = ConvertTo-Json -InputObject $hunkArgv -Compress
        $hunkPayload = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($hunkJson))
        $hunkRunner = @'
node.exe -e 'const [entry, ...args] = JSON.parse(Buffer.from(process.env.PSMUX_HUNK_ARGV, ''base64'')); process.argv = [process.execPath, entry, ...args]; delete process.env.PSMUX_HUNK_ARGV; require(entry);'
exit $LASTEXITCODE
'@
        $hunkEncodedRunner = [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($hunkRunner))
        psmux split-window -h -c (Get-Location).ProviderPath -e "PSMUX_HUNK_ARGV=$hunkPayload" -- powershell.exe -NoLogo -NoProfile -EncodedCommand $hunkEncodedRunner
    }

    function ho {
        Invoke-HunkSplit @('open') @($args) $MyInvocation
    }

    function hd {
        Invoke-HunkSplit @('diff') @($args) $MyInvocation
    }

    function hds {
        Invoke-HunkSplit @('diff', '--staged') @($args) $MyInvocation
    }

    function hs {
        Invoke-HunkSplit @('show') @($args) $MyInvocation
    }
}
