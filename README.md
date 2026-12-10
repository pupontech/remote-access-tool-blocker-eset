
# vibe coded use at your own risk
# Remote Access Tool Blocker: ESET website list

> Designed by [pupontech](https://github.com/pupontech) in collaboration with Rubin IT. Split out of
> [remote-access-tool-blocker](https://github.com/pupontech/remote-access-tool-blocker) on 2026-12-10; its earlier
> history is in that repository.

This builds a list of the websites behind the remote-access tools that tech-support scammers use (AnyDesk,
TeamViewer, ScreenConnect, RustDesk, UltraViewer, Supremo, AeroAdmin and many more): their download pages and web
consoles. You import the list into ESET's web filter, the "List of blocked addresses". It's only for PCs that run
ESET, and it doesn't need administrator rights.

It's the optional second layer. The main tool,
[Remote Access Tool Blocker](https://github.com/pupontech/remote-access-tool-blocker), blocks the programs
themselves with Windows App Control, wherever they are, and needs no antivirus. Use that first. If the PC was
already hit, start with [SC-VirusCleaner](https://github.com/pupontech/SC-VirusCleaner).

![The Block the Remote-Access Websites window](docs/images/window.png)

## Quick start

1. Download `eset-website-list-<version>.zip` from the latest release and extract it anywhere on the PC.
2. Double-click `START-HERE.bat`.
3. Choose **Build the ESET website list** and press **Start**.
4. Tick the tools whose websites to block and press **Build the list**. TeamViewer, AnyDesk and RustDesk start
   ticked, Splashtop starts unticked. Untick anything the customer uses.
5. The window writes `eset-blocked-urls.txt`, copies its file path to the clipboard, and opens the folder with the
   file selected, the list in Notepad, ESET, and the guide `HOW-TO-IMPORT.txt`. It also copies the ESET-aware undo
   tool to `C:\RemoteAccessToolBlocker`.
6. Import the file into ESET by hand, as described below.

The window's other two choices, Open the list folder and Open the list in Notepad, reopen the list without
rebuilding it. The How to use this tool button in the header opens a one-page guide.

### Importing into ESET (by hand)

This step can't be automated. ESET's URL list is a GUI import with no interface a script can use, and this project
won't guess at ESET's configuration XML. The window builds the list and opens everything you need, but it can't
import the list and can't check that you did. Until you do, the website block isn't active, so don't skip it and
don't assume someone else did it.

1. In ESET, press F5, then go to Protections > Web access protection > URL list management > Address list > Edit.
2. Add a new list of type Blocked, named `RMM scam block (lolrmm)`, with List active ticked.
3. Inside it, choose Import. Paste the copied file path into File name, then press Open. If the clipboard copy
   failed, browse to the file in the folder that opened. Don't paste the path into Enter multiple values.
4. Press OK on every window to save.
5. Test a website that's actually in the file, for example `anydesk.com` if AnyDesk was ticked.

Read the list before you import it. It includes some domains that are also used for ordinary things, like antivirus
updates, SaaS apps and VPNs (Sophos, GoTo, Tailscale, Ninite and similar). They're marked optional in
`url-review.csv` next to the list; delete any the customer needs from the import file. Shared platforms such as
github.com, google.com and amazonaws.com are never blocked at their root.

To undo it, remove the named list or untick List active. Leave any entries that were there before alone.

[`docs/eset-import-guide.md`](docs/eset-import-guide.md) and the guide that opens in Notepad have the same steps.

### Running it without the window

The window is built on the [Script-Gui-Architecture](https://github.com/pupontech/Script-Gui-Architecture) kit
(PowerShell 5.1 and WPF, kit revision 2026-12-10.1). It holds none of the tool's logic. Every choice runs one
console script, `Block-The-Websites.ps1`, with the arguments listed in `gui\steps.json`, and the script works the
same way on its own:

```powershell
.\Block-The-Websites.ps1 -Action Build -BlockTeamViewer -BlockAnyDesk -BlockRustDesk
.\Block-The-Websites.ps1 -Action OpenFolder
.\Block-The-Websites.ps1 -Action OpenList
```

Exit codes: 0 done, 2 no list has been built yet, 3 the list generator failed or wrote nothing, 11 part of the kit
is missing. The list goes to `%USERPROFILE%\LOLRMM-UrlList\latest\eset-blocked-urls.txt`. `Run-LolrmmUrlList.bat`
runs the generator from the console.

### Undoing it later

Building the list copies the ESET-aware undo tool to `C:\RemoteAccessToolBlocker`. If Remote Access Tool Blocker
put its Windows-only undo tool there earlier, this one replaces it, so there's only ever one and it matches what was
blocked on the PC:

```
C:\RemoteAccessToolBlocker\
  Run-Revert.bat                          <- double-click this
  Revert-RemoteAccessBlock.ps1            (removes the App Control policy if there is one; the ESET list by hand)
  docs\eset-remove-guide.txt
  README.txt
```

| Command | What it does |
|---|---|
| `Run-Revert.bat` | Backs up, removes the App Control policy if one is installed, then opens ESET and the removal guide. |
| `Run-Revert.bat -WhatIf` | Shows every step and changes nothing. |
| `Run-Revert.bat -Restore` | Puts a backed-up block back. |

The undo tool can't take the list out of ESET for you. It backs up the generated list, opens ESET and
`docs\eset-remove-guide.txt`, and tells you what to click. If you imported into ESET's built-in list instead of a
list of your own, the guide warns you to check whether it was empty before, because ESET can't undo that removal.

## Other ESET layers

ESET's "potentially unsafe applications" setting is one manual switch and the backstop for unsigned or unknown
tools. In ESET's advanced setup, search for `unsafe` and turn on detection of potentially unsafe applications.

The HIPS path list (`src/eset/Get-LolrmmHipsList`) is experimental, read-only and not wired into the window. Path
rules miss portable and renamed copies, which is why the App Control tool exists.

More detail is in [`docs/how-it-works.md`](docs/how-it-works.md).

## Limits

- The import is manual, and the tool can't check it.
- The list only covers HTTP and HTTPS, and HTTPS needs ESET's SSL/TLS filtering turned on. A tool that's already
  installed and talks its own protocol can still connect. That's what the App Control tool is for.
- The window has been tested against a stub script and a sample catalogue, and the real script has been run end to
  end with a stand-in generator. Nobody has yet imported a list into a real ESET install as part of these tests.

## Customizing the list

| Goal | File | What to change |
|---|---|---|
| Block extra websites | `src/eset/Get-LolrmmUrlList.v*.ps1` | Add the domain to the `$ExtraDomain` default |
| Never block a website (the domain and everything under it) | `kit/Block-The-Websites.ps1` | Add it to `$allow = @('eset.com')`, and to the `$AllowDomain` default in `Get-LolrmmUrlList` for command-line runs. The window's script passes its own allow-list, which replaces the generator's default. |
| Leave a tool's websites out completely | `kit/Block-The-Websites.ps1` | Add the tool's name to `$exTools`. It matches catalogue names with `-like *name*`. |
| Mark a domain as review-before-import | `src/eset/Get-LolrmmUrlList.v*.ps1` | `$OptionalDomain`. The domain stays in the import file; it's only flagged in `url-review.csv`. |
| Never block a shared platform root (CDNs, cloud hosts) | same | `$ProtectedRoot` |
| Default tick boxes in the window | `kit/gui/steps.json` | `"Checked"` under `Asks.Choose.Checks`. Keep them equal to Remote Access Tool Blocker's default (T1A1S0R1); `tests/Test-ImportWorkflow.ps1` checks them. |

Technicians only get list changes in a new release ZIP.

## Tests and release

The tests need no administrator rights and change nothing on the PC (Windows PowerShell 5.1):

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File kit\tests\gui\Test-Gui.ps1       # the window kit
powershell -NoProfile -ExecutionPolicy Bypass -File tests\Test-GuiCallParity.ps1     # every mode against a stub script
powershell -NoProfile -ExecutionPolicy Bypass -File tests\Test-ImportWorkflow.ps1    # generator on a sample catalogue, real script end to end
powershell -NoProfile -ExecutionPolicy Bypass -File tests\Test-EsetHandoff.ps1       # opening ESET and opening the guide fail independently
```

```bash
./build/build-release.sh          # writes dist/eset-website-list-<version>.zip + .sha256
```

## Repository layout

```
kit/          START-HERE.bat, the window (gui/), its script Block-The-Websites.ps1, How to use.html,
              and the window kit's own tests (tests/gui/)
src/eset/     Get-LolrmmUrlList (website list), Get-LolrmmHipsList (experimental), HOW-TO-IMPORT.txt
revert/       Run-Revert.bat + Revert-RemoteAccessBlock (ESET-aware) + Install-ESET-Revert, docs/eset-remove-guide.txt
build/        build-release.sh
tests/        the tests above + verify-release-source.py
docs/         how-it-works, eset-import-guide, CHANGELOG, images
archive/      the original ESET HIPS prototype, kept for history
```

## Credits

- [LOLRMM](https://lolrmm.io) ([magicsword-io/LOLRMM](https://github.com/magicsword-io/LOLRMM), Apache-2.0)
  catalogues remote-access tools and their network addresses. The lists generated here come from its data. See
  [`NOTICE`](NOTICE).
- The window is [Script-Gui-Architecture](https://github.com/pupontech/Script-Gui-Architecture).

## Disclaimer

Provided as is, without warranty of any kind. Read the list before you import it, because blocking a website can
cut off a service the customer depends on.

This project isn't affiliated with, endorsed by or supported by ESET or any of the vendors named. All trademarks
belong to their owners.

Licensed under the Apache License 2.0; see [`LICENSE`](LICENSE).
