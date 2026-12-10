param([string]$RepoRoot = (Split-Path $PSScriptRoot -Parent))
$ErrorActionPreference = 'Stop'
function Assert($ok, [string]$message) { if (-not $ok) { throw $message }; Write-Host "PASS: $message" }
# The window's defaults must match Remote Access Tool Blocker's default (T1A1S0R1).
# The defaults live in the window's gui\steps.json (the "Choose" Ask), not in WinForms code.
foreach ($kit in 'kit') {
    $catalog = Get-Content -Raw (Join-Path $RepoRoot 'kit/gui/steps.json') | ConvertFrom-Json
    $checks = @($catalog.Asks.Choose.Checks)
    # scam-abused tools start blocked; Splashtop (often the shop's own support tool) starts allowed
    foreach ($name in 'TeamViewer', 'AnyDesk', 'RustDesk') {
        Assert (@($checks | Where-Object { $_.Key -eq $name -and $_.Checked }).Count -eq 1) "window: $name defaults ticked (blocked)"
    }
    Assert (@($checks | Where-Object { $_.Key -eq 'Splashtop' -and -not $_.Checked }).Count -eq 1) "window: Splashtop defaults unticked (allowed)"
}
$engine = (Get-Item (Join-Path $RepoRoot 'kit/Block-The-Websites.ps1')).FullName
$websiteSource = Get-Content -Raw $engine
Assert ($websiteSource.Contains('Set-Clipboard -Value $UrlListFile')) 'website tool copies import path, not list contents'
Assert ($websiteSource.IndexOf('Open-ListFolder $true') -lt $websiteSource.IndexOf('$instEset =')) 'folder opens before optional undo installation'
$work = Join-Path ([IO.Path]::GetTempPath()) ('blocker-test-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory $work | Out-Null
try {
    $fixture = Join-Path $work 'catalogue.json'
    $tools = @(1..100 | ForEach-Object { @{ Name = "Tool$_"; Details = @{ Website = '' }; Artifacts = @{ Network = @(@{ Domains = @("tool$_.example") }) } } })
    $tools[0].Artifacts.Network[0].Domains = @('sophos.com', 'anydesk.com', 'rustdesk.com', 'splashtop.com', 'teamviewer.com', 'github.com')
    $tools | ConvertTo-Json -Depth 8 | Set-Content -Encoding UTF8 $fixture
    $out = Join-Path $work 'list folder'
    $gen = (Get-ChildItem "$RepoRoot/src/eset/Get-LolrmmUrlList.v*.ps1" | Select-Object -First 1).FullName
    New-Item -ItemType Directory $out | Out-Null
    Set-Content (Join-Path $out 'eset-blocked-urls-optional.txt') 'stale sentinel'
    & $gen -JsonPath $fixture -OutDir $out
    $entries = @(Get-Content (Join-Path $out 'eset-blocked-urls.txt'))
    Assert ($entries -contains '*.sophos.com') 'combined list includes previously optional entries'
    Assert (-not (Test-Path (Join-Path $out 'eset-blocked-urls-optional.txt'))) 'stale second import list removed'
    foreach ($root in 'anydesk.com', 'rustdesk.com', 'splashtop.com', 'teamviewer.com', 'github.com') {
        Assert ($entries -notcontains "*.$root") "$root excluded from default list"
    }
    Assert ($entries.Count -eq @($entries | Sort-Object -Unique).Count) 'combined list deduplicated'
    if ($env:OS -eq 'Windows_NT') {
        # Run the REAL program-2 engine end to end in a standalone kit folder (the release layout):
        # the generator beside it is a stub that calls the real one on the fixture (no download), the
        # undo-tool installer fails on purpose, and Start-Process only records what would be opened.
        $kitDir = Join-Path (Join-Path $work 'kit (1)') '2'
        New-Item -ItemType Directory -Force $kitDir | Out-Null
        Copy-Item -LiteralPath $engine -Destination $kitDir
        Set-Content -LiteralPath (Join-Path $kitDir 'HOW-TO-IMPORT.txt') -Value 'fixture guide'
        $stubGen = "param([string]`$OutDir, [string]`$ExcludeTool, [string]`$AllowDomain)`r`n" +
            "& '$gen' -JsonPath '$fixture' -OutDir `$OutDir -ExcludeTool `$ExcludeTool -AllowDomain `$AllowDomain`r`nexit `$LASTEXITCODE`r`n"
        [IO.File]::WriteAllText((Join-Path $kitDir 'Get-LolrmmUrlList.v2000-01-01.1.ps1'), $stubGen)
        [IO.File]::WriteAllText((Join-Path $kitDir 'Install-ESET-Revert.v2000-01-01.1.ps1'), "Write-Host 'controlled installer failure'`r`nexit 1`r`n")
        $opened = Join-Path $work 'opened.txt'
        $wrapper = Join-Path $work 'run-engine.ps1'
        [IO.File]::WriteAllText($wrapper, ("function Start-Process { param(`$FilePath, `$ArgumentList) Add-Content -LiteralPath '$opened' -Value (`$FilePath + '|' + `$ArgumentList) }`r`n" +
            "& '" + (Join-Path $kitDir 'Block-The-Websites.ps1') + "' @args`r`nexit `$LASTEXITCODE`r`n"))
        $home2 = Join-Path $work 'profile'
        New-Item -ItemType Directory $home2 | Out-Null
        $oldProfile = $env:USERPROFILE
        try {
            $env:USERPROFILE = $home2
            $UrlListFile = Join-Path $home2 'LOLRMM-UrlList\latest\eset-blocked-urls.txt'
            $engineOut = & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $wrapper -Action Build -BlockTeamViewer -BlockAnyDesk -BlockRustDesk | Out-String
            Assert ($LASTEXITCODE -eq 0) ('engine Build exits 0 even when the undo installer fails :: ' + $engineOut)
            Assert (Test-Path -LiteralPath $UrlListFile) 'engine writes the import file under %USERPROFILE%'
            Assert ($engineOut -match [regex]::Escape('LISTFILE: ' + $UrlListFile)) 'engine names the import file for the window'
            $built = @(Get-Content -LiteralPath $UrlListFile)
            Assert ($built -contains '*.anydesk.com') 'ticked AnyDesk: its website is on the list'
            Assert ($built -notcontains '*.splashtop.com') 'unticked Splashtop: left off the list'
            Assert ($engineOut -match 'controlled installer failure') 'undo installer failure stays visible'
            Assert ((Get-Clipboard -Raw).TrimEnd("`r", "`n") -eq $UrlListFile) 'clipboard contains exact import file path'
            $log = @(Get-Content -LiteralPath $opened)
            Assert (@($log | Where-Object { $_ -eq ('explorer.exe|/select,"' + $UrlListFile + '"') }).Count -eq 1) 'Explorer selects import file even when undo installer fails'
            Assert (@($log | Where-Object { $_ -eq ('notepad.exe|"' + $UrlListFile + '"') }).Count -eq 1) 'Notepad opens the quoted import file path'
            Assert (@($log | Where-Object { $_ -like 'notepad.exe|*HOW-TO-IMPORT.txt"' }).Count -eq 1) 'the import guide is opened'
            # Open list: opens the existing file, never rebuilds it.
            $before = (Get-FileHash -LiteralPath $UrlListFile).Hash
            Remove-Item -LiteralPath $opened
            $null = & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $wrapper -Action OpenList | Out-String
            $log = @(Get-Content -LiteralPath $opened)
            Assert ($LASTEXITCODE -eq 0 -and $log.Count -eq 1 -and $log[0] -eq ('notepad.exe|"' + $UrlListFile + '"')) 'Open list opens the existing file in Notepad'
            Assert ((Get-FileHash -LiteralPath $UrlListFile).Hash -eq $before) 'Open list leaves import bytes unchanged'
            Remove-Item -LiteralPath $UrlListFile, $opened
            $missing = & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $wrapper -Action OpenList | Out-String
            Assert ($LASTEXITCODE -eq 2 -and -not (Test-Path -LiteralPath $opened) -and $missing -match 'No list has been built') 'missing list: exit 2, no Notepad, says to build first'
        } finally { $env:USERPROFILE = $oldProfile }
    } else { Write-Host 'Windows engine/clipboard assertions deferred to Windows CI' }
} finally { Remove-Item -LiteralPath $work -Recurse -Force }
