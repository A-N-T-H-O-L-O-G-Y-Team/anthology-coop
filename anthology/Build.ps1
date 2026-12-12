[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$GnsRuntime,
    [Parameter(Mandatory)][string]$Output,
    [string]$WindowsSdk = '10.0.26100.0'
)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$runtime = (Resolve-Path -LiteralPath $GnsRuntime).Path
$archive = [IO.Path]::GetFullPath($Output)
$findVS = Join-Path ${env:ProgramFiles(x86)} 'Microsoft Visual Studio\Installer\vswhere.exe'
$vs = & $findVS -latest -products '*' -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath
if (!$vs) { throw 'MSVC v143 (x64) is required.' }
function Check-Exit([string]$step) {
    if ($LASTEXITCODE -ne 0) { throw "$step failed (exit $LASTEXITCODE)." }
}
$gnsRevision = 'fa489fd2cb0fc86ef2503e330935d3eb03a6a064'
$oldCl = $env:_CL_
Push-Location $root
try {
    git submodule update --init -- 'src/3rd party/optick-git'
    Check-Exit 'Optick checkout'
    if (!(Test-Path -LiteralPath '_gns-src')) {
        git clone --branch v1.5.1 --depth 1 --filter=blob:none --sparse https://github.com/ValveSoftware/GameNetworkingSockets.git _gns-src
        Check-Exit 'GameNetworkingSockets checkout'
        git -C _gns-src sparse-checkout set include
        Check-Exit 'GameNetworkingSockets headers'
    }
    if ((git -C _gns-src rev-parse HEAD) -ne $gnsRevision) { throw 'Unexpected GameNetworkingSockets revision.' }
    $animations = '3rd party mods/xAGNA/xagna-1.05-source.zip'
    if (!(Test-Path -LiteralPath $animations -PathType Leaf)) {
        $url = 'https://codeload.github.com/chemzs-stalker/xAGNA/zip/ee919be35c1ef4bc4cfc2ad58fc1b1c1d0baf027'
        $tmp = "$animations.pending"
        try {
            Invoke-WebRequest -UseBasicParsing -Uri $url -OutFile $tmp
            if ((Get-FileHash -LiteralPath $tmp).Hash -ne 'b6011fb31240456105b27f8ed33303291984ed8cfb0d9495371d121f5bbc2013') { throw 'Invalid xAGNA download.' }
            [IO.File]::Move((Resolve-Path -LiteralPath $tmp).Path, (Join-Path $root $animations))
        } finally {
            if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp }
        }
    }
    & "$vs\Common7\Tools\Launch-VsDevShell.ps1" -Arch amd64 -HostArch amd64 -SkipAutomaticLocation
    $env:_CL_ = '/MP2 /GL- /Z7'
    & "$vs\MSBuild\Current\Bin\amd64\MSBuild.exe" src\engine.sln /t:Build /p:Configuration=DX11-AVX /p:Platform=x64 /p:XrrLanOnly=true /p:PlatformToolset=v143 "/p:WindowsTargetPlatformVersion=$WindowsSdk" /m:2 /nr:false /nologo /v:minimal
    Check-Exit 'Engine build'
    cl /nologo /std:c++17 /EHsc /MT /O2 /Fo_build\Start-xrRazom.obj /Fe_build\Start-xrRazom.exe anthology\Start.cpp /link /SUBSYSTEM:WINDOWS
    Check-Exit 'Launcher build'
    [IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($archive)) | Out-Null
    py -3 -B anthology\package.py $runtime $archive
    Check-Exit 'Packaging'
} finally {
    $env:_CL_ = $oldCl
    Pop-Location
}
