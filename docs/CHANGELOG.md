# Changelog

## 2026.12.10.1 - Own repository; new window

- **Split out of [remote-access-tool-blocker](https://github.com/pupontech/remote-access-tool-blocker)**, where
  this was "program 2" (folder `2` of the full kit). Its history up to 2026.10.20.1 is in that repository's
  `docs/CHANGELOG.md`.
- **The window is rebuilt on the [Script-Gui-Architecture](https://github.com/pupontech/Script-Gui-Architecture)
  kit (revision 2026-12-10.1).** Its choices (Build the ESET website list, Open the list folder, Open the list in
  Notepad) run one console engine, `kit/Block-The-Websites.ps1` (`-Action Build|OpenFolder|OpenList` plus
  `-BlockTeamViewer`, `-BlockAnyDesk`, `-BlockSplashtop`, `-BlockRustDesk`). No administrator rights needed.
- Fix: the ESET-aware undo-tool installer is now found in the repository layout too (`revert/`); before, the
  window only found it beside itself in a release ZIP.
- The release is one ZIP, `eset-website-list-<version>.zip`, with no App Control scripts or policies.
- Tests: the kit's `Test-Gui.ps1`, `tests/Test-GuiCallParity.ps1` (stub engine), `tests/Test-ImportWorkflow.ps1`
  (generator on a fixture and the real engine end to end with Start-Process recorded) and
  `tests/Test-EsetHandoff.ps1`.

Validation limits: importing into a real ESET installation remains an owner live check.
