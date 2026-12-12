[CmdletBinding()]
param([switch]$Check, [string]$ModOrganizer)
$ErrorActionPreference = 'Stop'
$game = Split-Path -Parent $PSScriptRoot
$exe = Join-Path $PSScriptRoot 'bin\AnthologyXRazom.exe'
foreach ($file in @($exe, "$PSScriptRoot\bin\Start-xrRazom.exe", "$PSScriptRoot\bin\GameNetworkingSockets.dll", "$PSScriptRoot\archives\anthology_xrrazom.xdb0", "$game\fsgame.ltx")) {
    if (!(Test-Path -LiteralPath $file -PathType Leaf)) { throw "Missing $file" }
}
$cfgPath = Join-Path $game 'fsgame_xrrazom.ltx'
$app = Join-Path (Split-Path -Parent $game) 'appdata_xrrazom'
[IO.Directory]::CreateDirectory($app) | Out-Null
$encoding = [Text.Encoding]::GetEncoding(1251)
$fs = [IO.File]::ReadAllText("$game\fsgame.ltx", $encoding)
$alias = [regex]'(?m)^\$app_data_root\$[^\r\n]*'
if ($alias.Matches($fs).Count -ne 1) { throw 'Expected one app_data_root in fsgame.ltx.' }
$fs = $alias.Replace($fs, { '$app_data_root$ = true | false | $fs_root$ | ..\appdata_xrrazom\' })
$fs = $fs.TrimEnd() + [Environment]::NewLine + '$arch_xrrazom$ = false | false | $fs_root$ | xrRazom\archives\' + [Environment]::NewLine
[IO.File]::WriteAllText($cfgPath, $fs, $encoding)
if (!$ModOrganizer) {
    $instances = @(Get-ChildItem -LiteralPath (Split-Path -Parent $game) -Directory | ForEach-Object {
        $mo = Join-Path $_.FullName 'ModOrganizer.exe'
        if (Test-Path -LiteralPath $mo) { $mo }
    })
    if ($instances.Count -ne 1) { throw 'Specify -ModOrganizer with the full path to ModOrganizer.exe.' }
    $ModOrganizer = $instances[0]
}
foreach ($seed in @(@('appdata\user.ltx','user.ltx'),@('gamedata\configs\axr_options.ltx','axr_options.ltx'))) {
    $from = Join-Path $game $seed[0]
    $to = Join-Path $app $seed[1]
    if ((Test-Path -LiteralPath $from) -and !(Test-Path -LiteralPath $to)) { [IO.File]::Copy($from,$to,$false)
        if ($seed[1] -eq 'user.ltx') { [IO.File]::AppendAllText($to, "`r`nxrr_host_steam off`r`n", $encoding) }
    }
}
if ($Check) { Write-Output "Ready: $exe"; exit 0 }
# MO2 2.5 parses a relative ASCII executable name reliably in localized game paths.
$argsMO = 'run xrRazom\bin\Start-xrRazom.exe' 
$start = New-Object System.Diagnostics.ProcessStartInfo
$start.FileName = $ModOrganizer
$start.Arguments = $argsMO
$start.WorkingDirectory = $game
$start.UseShellExecute = $false
$child = [Diagnostics.Process]::Start($start)
$child.WaitForExit()
exit $child.ExitCode
