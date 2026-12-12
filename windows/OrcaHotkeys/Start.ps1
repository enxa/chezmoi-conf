$ErrorActionPreference = 'Stop'

# Add AutoHotkey script names here; paths are relative to this folder.
$hotkeyScripts = @(
    'RevealInExplorer.ahk'
)

$runtimePath = Join-Path $PSScriptRoot 'AutoHotkey64.exe'
if (-not (Test-Path -LiteralPath $runtimePath -PathType Leaf)) {
    throw "AutoHotkey runtime not found: $runtimePath"
}

# Check every path before starting any scripts.
$scriptPaths = foreach ($scriptName in $hotkeyScripts) {
    $scriptPath = Join-Path $PSScriptRoot $scriptName
    if (-not (Test-Path -LiteralPath $scriptPath -PathType Leaf)) {
        throw "AutoHotkey script not found: $scriptPath"
    }
    $scriptPath
}

foreach ($scriptPath in $scriptPaths) {
    Start-Process -FilePath $runtimePath -ArgumentList ('"' + $scriptPath + '"') -WorkingDirectory $PSScriptRoot -WindowStyle Hidden
}
