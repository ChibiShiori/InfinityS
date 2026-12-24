#requires -Version 5.1
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$Setup,
    [Parameter(Mandatory)][ValidatePattern("^[a-fA-F0-9]{64}$")][string]$Sha256,
    [ValidateNotNullOrEmpty()][string]$InstallDirectory,
    [switch]$VerifyOnly
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$file = Get-Item -LiteralPath $Setup
if ($file.Name -notmatch '^InfinityS-([0-9]+[.][0-9]+[.][0-9]+)-windows-x64-setup[.]exe$') { throw 'Expected an InfinityS x64 setup asset.' }
$version = $Matches[1]
if ((Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash -ne $Sha256) { throw "SHA-256 mismatch. Do not run this installer." }
if ($VerifyOnly) { Write-Output "SHA-256 OK: $($file.Name)"; return }
if ([Environment]::OSVersion.Version.Build -lt 19041 -or ($env:PROCESSOR_ARCHITEW6432 -ne "AMD64" -and $env:PROCESSOR_ARCHITECTURE -ne "AMD64")) { throw "Windows x64 19041 or newer required" }
if (Get-Process -Name v2rayN -ErrorAction SilentlyContinue) { throw "Exit the running client from its tray menu first." }
$arguments = '/S'
if ($PSBoundParameters.ContainsKey('InstallDirectory')) {
    if ($InstallDirectory.Replace('\', '/') -notmatch '^(?:[A-Za-z]:/|//[^/]+/[^/]+/)' -or
        $InstallDirectory.IndexOfAny([IO.Path]::GetInvalidPathChars()) -ge 0) {
        throw "Provide an absolute installation path."
    }
    $dir = [IO.Path]::GetFullPath($InstallDirectory)
    if ($dir -eq [IO.Path]::GetPathRoot($dir)) { throw "Choose an installation subfolder." }
    # NSIS consumes the unquoted remainder of the command line, including spaces.
    $arguments += " /D=$dir"
}
$process = Start-Process -FilePath $file.FullName -ArgumentList $arguments -PassThru -Wait
if ($process.ExitCode -ne 0) { throw "Setup exit code: $($process.ExitCode)" }
if (-not $PSBoundParameters.ContainsKey('InstallDirectory')) {
    $key = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\InfinityS'
    $dir = Get-ItemPropertyValue -LiteralPath $key -Name InstallLocation
}
$manifest = Get-Content -Raw -Encoding UTF8 -LiteralPath (Join-Path $dir 'InfinityS.manifest.json') | ConvertFrom-Json
if ($manifest.name -ne "InfinityS" -or $manifest.version -ne $version) { throw "Installed version mismatch" }
foreach ($item in $manifest.files.PSObject.Properties) {
    $path = Join-Path $dir $item.Name
    if ((Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash -ne $item.Value) { throw "Installed file mismatch: $($item.Name)" }
}
Write-Output "InfinityS $version installed and verified in $dir. The client was not started."
