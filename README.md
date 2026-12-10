
# vibe coded use at your own risk
# Remote Access Tool Blocker: ESET website list

> Designed by [pupontech](https://github.com/pupontech) in collaboration with Rubin IT. Split out of
> [remote-access-tool-blocker](https://github.com/pupontech/remote-access-tool-blocker) on 2026-12-10; its earlier
> history is in that repository.

Builds the list of the **websites** (download pages and web consoles) of the remote-access tools that
tech-support scammers abuse (AnyDesk, TeamViewer, ScreenConnect, RustDesk, UltraViewer, Supremo, AeroAdmin and
many more) for **ESET's web filter** ("List of blocked addresses"). Only for PCs that run ESET. No administrator
rights needed.

**This is the optional second layer.** The main tool is
[Remote Access Tool Blocker](https://github.com/pupontech/remote-access-tool-blocker): it blocks the *programs*
themselves with Windows App Control, wherever they are, and needs no antivirus. Use that first. Cleaning up a PC
that was already hit? Start with [SC-VirusCleaner](https://github.com/pupontech/SC-VirusCleaner).

![The Block the Remote-Access Websites window](docs/images/window.png)

---

## Quick start

1. Download `eset-website-list-<version>.zip` from the latest release and extract it anywhere on the PC.
2. Double-click **`START-HERE.bat`**.
3. Choose **Build the ESET website list** and press **Start**.
4. Tick the tools whose websites to block. **TeamViewer, AnyDesk and RustDesk start ticked; Splashtop starts
   unticked.** Untick a tool the customer uses. Press **Build the list**.
5. The window writes `eset-blocked-urls.txt`, copies its **file path** to the clipboard, and opens the folder (file
   selected), the list in Notepad, ESET, and the guide `HOW-TO-IMPORT.txt`. It also installs the ESET-aware undo
   tool to `C:\RemoteAccessToolBlocker`.
6. **Import the file into ESET BY HAND**, following the steps below.

The window's other choices, **Open the list folder** and **Open the list in Notepad**, reopen the list without
rebuilding it. **How to use this tool** in the header opens a short help page.

### The ESET import: **MUST BE DONE BY HAND BY A TECHNICIAN**

> **This step cannot be automated.** ESET's URL list is a GUI import with no scriptable interface, and this
> project deliberately does not guess at ESET's configuration XML. The window builds the list and opens everything
> you need, but it **cannot** import it and **cannot** check that you did.
>
> **Do not skip this step and do not assume it happened.** Until it is done, the website layer is not active.

1. In ESET, press **F5** > **Protections** > **Web access protection** > **URL list management** > **Address list /
   Edit**.
2. Add a new list of type **Blocked**, named **RMM scam block (lolrmm)**, with **List active** ticked.
3. Inside it choose **Import**. Paste the copied **file path into File name**, then **Open**. If the clipboard copy
   failed, browse to the file in the folder that opened. Do not paste the path into **Enter multiple values**.
4. Click **OK** on every window to save.
5. Test a website that actually appears in the generated file, for example `anydesk.com` if AnyDesk was ticked.

**Review before import:** the combined list includes domains that are also used legitimately (AV updates, SaaS,
VPN: Sophos, GoTo, Tailscale, Ninite and similar). They are marked optional in `url-review.csv` next to the list;
remove services the customer needs from the import file. Shared platform roots (github.com, google.com,
amazonaws.com and similar) are never blocked at their root.

To undo, remove this named list or untick **List active**. Do not remove unrelated pre-existing entries.

See [`docs/eset-import-guide.md`](docs/eset-import-guide.md) and the guide that opens in Notepad.

### The window

The window is built on the [Script-Gui-Architecture](https://github.com/pupontech/Script-Gui-Architecture) kit
(PowerShell 5.1 + WPF, kit revision 2026-12-10.1). It holds none of the tool's logic: it runs one console engine,
`Block-The-Websites.ps1`, with arguments named in `gui\steps.json`. The engine also works on its own:

```powershell
.\Block-The-Websites.ps1 -Action Build -BlockTeamViewer -BlockAnyDesk -BlockRustDesk
.\Block-The-Websites.ps1 -Action OpenFolder
.\Block-The-Websites.ps1 -Action OpenList
```

Exit codes: 0 done, 2 no list has been built yet, 3 the list generator failed or wrote nothing, 11 parts of the
kit not found. The list goes to `%USERPROFILE%\LOLRMM-UrlList\latest\eset-blocked-urls.txt`.
`Run-LolrmmUrlList.bat` runs the generator from the console.

### Undoing it later

Building the list installs the **ESET-aware** undo tool to `C:\RemoteAccessToolBlocker`. If Remote Access Tool
Blocker had installed its Windows-only undo tool there, this one replaces it, so exactly one variant is present
and it matches what was blocked on the PC:

```
C:\RemoteAccessToolBlocker\
  Run-Revert.bat                          <- double-click this
  Revert-RemoteAccessBlock.ps1            (removes the App Control policy if present, and the ESET list by hand)
  docs\eset-remove-guide.txt
  README.txt
```

| Command | What it does |
|---|---|
| `Run-Revert.bat` | Undo. Backs up first, removes the App Control policy if one is installed, then opens ESET and the removal guide. |
| `Run-Revert.bat -WhatIf` | **Dry run**: shows every step and changes nothing. |
| `Run-Revert.bat -Restore` | Put a previously backed-up block back. |

**The ESET list is the one part it cannot remove for you.** It backs up the generated list, opens ESET, opens
`docs\eset-remove-guide.txt`, and tells you exactly what to click. If you imported into ESET's own built-in list
rather than a list you created, the guide warns you to check it was empty beforehand: that removal is not
undoable from ESET's side.

---

## Other ESET layers

- **"Potentially unsafe applications"**: one manual toggle and the backstop for unsigned or unknown tools. In
  ESET's advanced setup, search for `unsafe` and enable **detection of potentially unsafe applications**.
- **HIPS path list** (`src/eset/Get-LolrmmHipsList`): experimental, read-only, not wired into the window. Path
  rules miss portable and renamed copies, which is why the App Control tool exists.

Details: [`docs/how-it-works.md`](docs/how-it-works.md).

## Limits

- **The import is manual** and the tool cannot verify it.
- **The website list only covers HTTP/HTTPS**, and HTTPS needs ESET's SSL/TLS filtering enabled. A tool that is
  already installed and connects over its own protocol may still connect: that is what the App Control tool is for.
- **The window's runs were tested against a stub engine and a fixture catalogue**, plus the real engine end to end
  with a stubbed generator. Importing into a real ESET installation is an owner live check.

---

## Customizing the list

| Goal | File | What to change |
|---|---|---|
| **Block extra websites** | `src/eset/Get-LolrmmUrlList.v*.ps1` | Add the domain to the `$ExtraDomain` default |
| **Never block a website** (this domain and everything under it) | `kit/Block-The-Websites.ps1` | Add it to `$allow = @('eset.com')`. Also add it to the `$AllowDomain` default in `Get-LolrmmUrlList` for command-line runs: **the engine passes its own allow-list, which replaces the generator's default.** |
| Leave a tool's websites out completely | `kit/Block-The-Websites.ps1` | Add the tool's name to `$exTools`. It matches catalogue names with `-like *name*`. |
| Mark a domain as *review before import* | `src/eset/Get-LolrmmUrlList.v*.ps1` | `$OptionalDomain`. It **is still in the import file**; it is only flagged in `url-review.csv`. |
| Never block a shared platform root (CDNs, cloud hosts) | same | `$ProtectedRoot` |
| **Default tick boxes** in the window | `kit/gui/steps.json` | `"Checked"` under `Asks.Choose.Checks`. Keep them equal to Remote Access Tool Blocker's default (T1A1S0R1); `tests/Test-ImportWorkflow.ps1` asserts them. |

Changes to the list reach technicians only in a new release ZIP.

---

## Tests and release

The tests need no administrator rights and change nothing on the PC (Windows PowerShell 5.1):

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File kit\tests\gui\Test-Gui.ps1       # the window kit
powershell -NoProfile -ExecutionPolicy Bypass -File tests\Test-GuiCallParity.ps1     # every mode against a stub engine
powershell -NoProfile -ExecutionPolicy Bypass -File tests\Test-ImportWorkflow.ps1    # generator on a fixture, real engine end to end
powershell -NoProfile -ExecutionPolicy Bypass -File tests\Test-EsetHandoff.ps1       # opening ESET and the guide fail independently
```

```bash
./build/build-release.sh          # writes dist/eset-website-list-<version>.zip + .sha256
```

## Repository layout

```
kit/          START-HERE.bat, the window (gui/), its engine Block-The-Websites.ps1, How to use.html,
              and the window kit's own tests (tests/gui/)
src/eset/     Get-LolrmmUrlList (website list), Get-LolrmmHipsList (experimental), HOW-TO-IMPORT.txt
revert/       Run-Revert.bat + Revert-RemoteAccessBlock (ESET-aware) + Install-ESET-Revert, docs/eset-remove-guide.txt
build/        build-release.sh
tests/        the tests above + verify-release-source.py
docs/         how-it-works, eset-import-guide, CHANGELOG, images
archive/      the original ESET HIPS prototype, kept for history
```

---

## Credits

- **[LOLRMM](https://lolrmm.io)** ([magicsword-io/LOLRMM](https://github.com/magicsword-io/LOLRMM), Apache-2.0):
  the catalogue of remote-access tools and their network artifacts. The lists generated here are derived from its
  data. See [`NOTICE`](NOTICE).
- The window: [Script-Gui-Architecture](https://github.com/pupontech/Script-Gui-Architecture).

## Disclaimer

Provided as-is, without warranty of any kind. Review the list before you import it: blocking a website may cut off
a service the customer relies on.

This project is not affiliated with, endorsed by, or supported by ESET or any of the vendors named. All
trademarks belong to their respective owners.

Licensed under the **Apache License 2.0**; see [`LICENSE`](LICENSE).
