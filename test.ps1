# Self-check for the key helpers. Uses fake keys only. Run: powershell -ExecutionPolicy Bypass -File test.ps1
$ErrorActionPreference = 'Continue'
$key = Join-Path $PSScriptRoot 'skills\shipspot\scripts\key.ps1'
$script:failed = 0
function Test-Case($Name, $Condition) { if ($Condition) { "ok   $Name" } else { "FAIL $Name"; $script:failed++ } }
function Invoke-Key { (powershell -NoProfile -ExecutionPolicy Bypass -File $key @args 2>&1 | Out-String) }

$fake = 'fake-key-for-test'
$hosts = 'shipspot-test.invalid', 'api.github.com'
$dir = Join-Path $HOME '.shipspot'
New-Item -ItemType Directory -Force $dir | Out-Null
$made = foreach ($h in $hosts) {
    $file = Join-Path $dir "$h.key"
    if (-not (Test-Path $file)) {  # never touch a real saved key
        ConvertTo-SecureString $fake -AsPlainText -Force | ConvertFrom-SecureString | Set-Content $file
        $file
    }
}
try {
    Test-Case 'saved key is found' ((Invoke-Key has shipspot-test.invalid) -match 'saved')
    Test-Case 'key is not stored as text' (-not ((Get-Content (Join-Path $dir 'shipspot-test.invalid.key') -Raw) -match $fake))
    Test-Case 'another host is refused' ((Invoke-Key call GET https://example.com/) -match 'No key saved')
    Test-Case 'userinfo trick is refused' ((Invoke-Key call GET https://shipspot-test.invalid@example.com/) -match 'Only plain https')
    Test-Case 'plain http is refused' ((Invoke-Key call GET http://shipspot-test.invalid/) -match 'Only plain https')
    Test-Case 'path as host is refused' ((Invoke-Key has ..\..\x) -match 'Not a plain host')
    $out = Invoke-Key call GET https://shipspot-test.invalid/
    Test-Case 'failed request does not print the key' ($out -match 'request failed' -and $out -notmatch $fake)
    if ($made -like '*api.github.com.key') {
        $out = Invoke-Key call GET https://api.github.com/zen
        Test-Case 'key is sent to its host (GitHub rejects the fake one)' ($out -match 'HTTP 401' -and $out -notmatch $fake)
    }
} finally {
    if ($made) { Remove-Item $made }
}

if (Get-Command bash -ErrorAction SilentlyContinue) {
    $sh = (Join-Path $PSScriptRoot 'skills\shipspot\scripts\key.sh') -replace '\\', '/'
    $out = (bash $sh call GET 'https://a.com@example.com/' 2>&1 | Out-String)
    Test-Case 'bash: userinfo trick is refused' ($out -match 'Only plain https')
    $out = (bash $sh has '../x' 2>&1 | Out-String)
    Test-Case 'bash: path as host is refused' ($out -match 'Not a plain host')
}

if ($script:failed) { "$script:failed failed"; exit 1 } else { 'all passed' }
