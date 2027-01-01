# key.ps1 set|has|forget <host>
# key.ps1 call <METHOD> <https-url> [-Body <file>] [-ContentType <type>] [-Header <name>]
# Keys are encrypted with Windows DPAPI: only this Windows user on this PC can read them.
# shortcut: keeps keys out of chat and files, not away from other programs running as you.
param(
    [Parameter(Mandatory)][ValidateSet('set', 'has', 'forget', 'call')][string]$Action,
    [Parameter(Mandatory)][string]$Target,
    [string]$Url,
    [string]$Body,
    [string]$ContentType = 'application/json',
    [ValidatePattern('^[A-Za-z0-9-]+\z')][string]$Header = 'Authorization'
)
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
$dir = Join-Path $HOME '.shipspot'

function Get-KeyFile([string]$Name) {
    if ($Name -notmatch '^([a-z0-9-]+\.)+[a-z0-9-]+\z') { throw "Not a plain host name: $Name" }
    Join-Path $dir "$($Name.ToLowerInvariant()).key"
}

if ($Action -ne 'call') {
    $file = Get-KeyFile $Target
    if ($Action -eq 'set') {
        $secure = Read-Host "API key for $Target (typing is hidden)" -AsSecureString
        if ($secure.Length -eq 0) { throw 'Nothing typed, nothing saved.' }
        New-Item -ItemType Directory -Force $dir | Out-Null
        ConvertFrom-SecureString $secure | Set-Content $file
        "saved for $Target"
    } elseif ($Action -eq 'has') {
        if (Test-Path $file) { 'saved' } else { 'missing'; exit 1 }
    } else {
        if (Test-Path $file) { Remove-Item $file }
        "removed $Target"
    }
    exit 0
}

# The host must be followed by /, ? or the end, so "https://good.com@evil.com" is refused.
if ($Url -notmatch '^https://(?<h>[A-Za-z0-9.-]+)(:443)?([/?]\S*)?\z') { throw 'Only plain https:// URLs are allowed.' }
$name = $Matches.h
$file = Get-KeyFile $name
if (-not (Test-Path $file)) { throw "No key saved for $name." }
$key = [Net.NetworkCredential]::new('', (Get-Content $file | ConvertTo-SecureString)).Password
$value = if ($Header -eq 'Authorization') { "Bearer $key" } else { $key }

[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$request = @{ Method = $Target; Uri = $Url; Headers = @{ $Header = $value }; UseBasicParsing = $true; MaximumRedirection = 0 }
if ($Body) { $request.InFile = $Body; $request.ContentType = $ContentType }
try {
    $response = Invoke-WebRequest @request
    "HTTP $([int]$response.StatusCode)"
    $response.Content
} catch {
    $failed = $_.Exception.Response
    if ($failed) {
        "HTTP $([int]$failed.StatusCode)"
        [IO.StreamReader]::new($failed.GetResponseStream()).ReadToEnd()
        $_.ErrorDetails.Message
    } else {
        "request failed: $($_.Exception.Message)"
    }
    exit 1
}
