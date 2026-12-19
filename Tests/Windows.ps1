$ErrorActionPreference = 'Stop'
$browser = Join-Path $env:ProgramFiles 'Google\Chrome\Application\chrome.exe'
$profileDir = Join-Path $env:RUNNER_TEMP ("CodeTap-" + [guid]::NewGuid().ToString())
function Test-CodeTapPage([string]$path, [string]$expected) {
    $uri = [System.Uri]::new((Resolve-Path $path).Path)
    $page = & $browser --headless --no-first-run --disable-sync --disable-background-networking "--user-data-dir=$profileDir" --virtual-time-budget=2500 --dump-dom $uri.AbsoluteUri | Out-String
    if ($LASTEXITCODE -ne 0 -or $page -notmatch $expected) { throw "Chrome failed the $path check" }
    Write-Output "Passed $path"
}
Test-CodeTapPage 'Tests/Fields.html' 'PASS 28 field checks'
Test-CodeTapPage '.build/CodeTap-demo.html' '048 621</output>'
