<#
.SYNOPSIS
  Program 2 - build the ESET "List of blocked addresses" for the remote-access tools' WEBSITES.
  The engine behind the program-2 window (gui\steps.json). It can also be run on its own in a console.

.DESCRIPTION
  -Action Build       downloads the LOLRMM catalogue, writes eset-blocked-urls.txt (one combined file), copies its
                      FILE PATH to the clipboard (and checks the copy), opens the folder with the file selected,
                      opens the list in Notepad, installs the ESET-aware undo tool, then opens ESET and
                      HOW-TO-IMPORT.txt.
  -Action OpenFolder  opens the folder holding the list, without rebuilding it.
  -Action OpenList    opens the list in Notepad, without rebuilding it.

  -BlockTeamViewer / -BlockAnyDesk / -BlockSplashtop / -BlockRustDesk choose which of the four optional tools'
  websites go on the list. Leave a switch out to leave that tool OFF the list, so a tool the customer uses
  is not blocked on the web.

  The import into ESET is a step a technician does BY HAND. This script cannot do it and cannot verify it.
  Needs ESET. Does not need administrator rights.

  Exit codes: 0 done, 2 no list has been built yet (Open*), 3 the URL list generator failed or wrote
  nothing, 11 the parts of the kit were not found.

  These lines are read by the window: "LISTFILE: <path>", "ENTRIES: <n>", "CLIPBOARD: copied|failed".
#>
[CmdletBinding()]
param(
    [ValidateSet('Build', 'OpenFolder', 'OpenList')][string]$Action = 'Build',
    [switch]$BlockTeamViewer,
    [switch]$BlockAnyDesk,
    [switch]$BlockSplashtop,
    [switch]$BlockRustDesk
)

$ErrorActionPreference = 'Stop'
$Here = $PSScriptRoot

# Where the generated ESET import file goes. Guarded: an unguarded Join-Path on an unset USERPROFILE
# would end the script before it printed anything.
if ($env:USERPROFILE) { $UrlOut = Join-Path $env:USERPROFILE 'LOLRMM-UrlList\latest' } else { $UrlOut = Join-Path $Here 'LOLRMM-UrlList\latest' }
$UrlListFile = Join-Path $UrlOut 'eset-blocked-urls.txt'

# ------------------------------------------------------------------ parts
# Repo layout: this file is kit/, the generators are in src/eset/ and the undo-tool installer in revert/.
# A release ZIP copies them side by side, so the folder beside this file is the fallback.
$Parts = @{ Eset = $Here; Revert = $Here }
$RepoRoot = Split-Path $Here -Parent
if (Test-Path -LiteralPath (Join-Path $RepoRoot 'src\eset')) { $Parts.Eset = Join-Path $RepoRoot 'src\eset' }
if (Test-Path -LiteralPath (Join-Path $RepoRoot 'revert')) { $Parts.Revert = Join-Path $RepoRoot 'revert' }

function Find-Newest([string]$Pattern, [string]$Dir) {
    Get-ChildItem -LiteralPath $Dir -Filter $Pattern -File -ErrorAction SilentlyContinue |
        Sort-Object Name -Descending | Select-Object -First 1 -ExpandProperty FullName
}
function Invoke-Part([string]$Path, [string[]]$PartArgs) {
    # A child process, so a part's own 'exit' cannot end this script. Its output goes to this console.
    & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $Path @PartArgs | Out-Host
    return $LASTEXITCODE
}
function Open-ListFolder([bool]$SelectFile) {
    # /select highlights the file itself, one click from ESET's Import dialog.
    try {
        if ($SelectFile -and (Test-Path -LiteralPath $UrlListFile)) { Start-Process explorer.exe -ArgumentList ('/select,"' + $UrlListFile + '"') }
        elseif (Test-Path -LiteralPath $UrlOut) { Start-Process explorer.exe -ArgumentList ('"' + $UrlOut + '"') }
        else { Write-Host ('  (the folder does not exist yet: ' + $UrlOut + ')') }
    } catch { Write-Host ('  Could not open the folder automatically. It is: ' + $UrlOut) }
}
function Open-ListInNotepad {
    try { Start-Process notepad.exe -ArgumentList ('"' + $UrlListFile + '"') }
    catch { Write-Host ('  Could not open the list in Notepad: ' + $_.Exception.Message) }
}
function Open-EsetAndGuide {
    # Independent conveniences: failure to open one must not skip the other.
    try {
        $egui = Get-ChildItem -Path (Join-Path $env:ProgramFiles 'ESET') -Filter egui.exe -Recurse -Depth 1 -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($egui) { Start-Process -FilePath $egui.FullName } else { Write-Host '  ESET was not found - open it from the Start menu.' }
    } catch { Write-Host ('  Could not open ESET: ' + $_.Exception.Message + '. Open it from the Start menu.') }
    try {
        $guide = Join-Path $Parts.Eset 'HOW-TO-IMPORT.txt'
        if (Test-Path -LiteralPath $guide -PathType Leaf) { Start-Process notepad.exe -ArgumentList ('"' + $guide + '"') }
        else { Write-Host '  (the guide HOW-TO-IMPORT.txt was not found next to this program.)' }
    } catch { Write-Host ('  Could not open the import guide: ' + $_.Exception.Message) }
}
function Write-ListState {
    if (Test-Path -LiteralPath $UrlListFile -PathType Leaf) {
        $n = @(Get-Content -LiteralPath $UrlListFile).Count
        Write-Host ('LISTFILE: ' + $UrlListFile)
        Write-Host ('ENTRIES: ' + $n)
        return $true
    }
    Write-Host ('No list has been built yet. It will be written to ' + $UrlListFile)
    return $false
}

# ---------------------------------------------------------------- run
Write-Host "Block the remote-access websites (ESET) - $Action"

if ($Action -eq 'OpenFolder') {
    $has = Write-ListState
    Open-ListFolder $has
    if (-not $has) { exit 2 }
    exit 0
}
if ($Action -eq 'OpenList') {
    if (-not (Write-ListState)) { exit 2 }
    Open-ListInNotepad
    exit 0
}

# Build
$urlScript = Find-Newest 'Get-LolrmmUrlList.v*.ps1' $Parts.Eset
if (-not $urlScript) { Write-Host ('The URL list generator Get-LolrmmUrlList.v*.ps1 was not found in ' + $Parts.Eset); exit 11 }

# An unticked tool is left out of the list entirely, and its domains are allowed.
$exTools = @('mstsc', 'NVDA'); $allow = @('eset.com'); $left = @()
if (-not $BlockSplashtop) { $exTools += 'Splashtop'; $allow += 'splashtop.com', 'splashtop.eu'; $left += 'Splashtop' }
if (-not $BlockTeamViewer) { $exTools += 'TeamViewer'; $allow += 'teamviewer.com'; $left += 'TeamViewer' }
if (-not $BlockAnyDesk) { $exTools += 'AnyDesk'; $allow += 'anydesk.com'; $left += 'AnyDesk' }
if (-not $BlockRustDesk) { $exTools += 'RustDesk'; $allow += 'rustdesk.com'; $left += 'RustDesk' }
Write-Host ('Left out of the list: ' + $(if ($left.Count) { $left -join ', ' } else { '(nothing)' }))
Write-Host ''

# powershell -File does not split arrays: pass one comma-joined value (the generator splits it).
$rc = Invoke-Part $urlScript @('-OutDir', $UrlOut, '-ExcludeTool', ($exTools -join ','), '-AllowDomain', ($allow -join ','))
if ($rc -ne 0) { Write-Host 'The URL list generator failed - see its output above.'; exit 3 }
if (-not (Test-Path -LiteralPath $UrlListFile)) { Write-Host ('The generator ran but wrote no file at ' + $UrlListFile); exit 3 }

Write-Host ''
[void](Write-ListState)

# ALWAYS name the file. The clipboard can fail silently, so read it back rather than assume.
$clipOk = $false
try {
    Set-Clipboard -Value $UrlListFile -ErrorAction Stop
    $back = Get-Clipboard -Raw -ErrorAction Stop
    $clipOk = ([string]$back).TrimEnd("`r", "`n") -eq $UrlListFile
} catch { $clipOk = $false }
if ($clipOk) { Write-Host 'CLIPBOARD: copied' } else { Write-Host 'CLIPBOARD: failed' }
Write-Host 'Tip: import it into a NEW list named "RMM scam block (lolrmm)" so undoing it is one click.'
Write-Host 'One combined list. Review url-review.csv next to it: it includes antivirus, SaaS and VPN domains.'

Open-ListFolder $true
Open-ListInNotepad

# The ESET-aware undo tool, now that this PC has an ESET layer. The Windows blocker (Remote Access Tool Blocker) installs its own (App Control only).
$instEset = Find-Newest 'Install-ESET-Revert.v*.ps1' $Parts.Revert
if ($instEset) {
    Write-Host ''
    Write-Host 'Installing the undo tool (it removes the list from ESET later) ...'
    try { if ((Invoke-Part $instEset @()) -ne 0) { Write-Host 'The undo installer failed; the import list is still ready.' } }
    catch { Write-Host ('The undo installer failed: ' + $_.Exception.Message + '. The import list is still ready.') }
} else {
    Write-Host 'The undo-tool installer Install-ESET-Revert.v*.ps1 was not found. The list can still be removed by hand in ESET.'
}

Open-EsetAndGuide
Write-Host ''
Write-Host 'LAST STEP, BY HAND: in ESET press F5 and follow the guide in Notepad -'
if ($clipOk) { Write-Host 'click Import, paste the copied FILE PATH into File name, then Open and OK.' }
else { Write-Host ('click Import and choose: ' + $UrlListFile) }
exit 0
