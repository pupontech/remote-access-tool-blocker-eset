# How it works

Technical detail behind the ESET layers. Read the [README](../README.md) first for the user-facing
description. The Windows program block (App Control by code-signing certificate) is a separate tool:
[Remote Access Tool Blocker](https://github.com/pupontech/remote-access-tool-blocker).

## The ESET layers

These are optional and only apply to PCs running ESET (consumer: NOD32, Internet Security, Security Ultimate,
"ESET Security").

### Website list (`Get-LolrmmUrlList`)

Turns the catalogue's tool domains into `eset-blocked-urls.txt` — roughly 406 masks, one per line, UTF-8 without a
BOM — which you paste into ESET's **List of blocked addresses**.

Mask rules it relies on (per ESET's help for "URL address list"): a leading `*.` also matches the bare domain, so
`*.anydesk.com` covers `anydesk.com` and every subdomain; `*` matches any text and `?` a single character; no
`http(s)://` prefix is needed.

Safety filters that keep it from breaking ordinary browsing:

- **Shared platforms are never blocked at their root** — `github.com`, `githubusercontent.com`, `google.com`,
  `zoho.com`, `amazonaws.com`, `windows.net`, `cloudflare.com` and similar. A specific host *under* one of them is
  kept, because that only blocks that host (one S3 bucket, `remotedesktop.google.com`).
- Placeholders (`user_managed`) and malformed masks are skipped.
- Entries already covered by a broader `*.domain` entry are folded into it.
- The list does not accept raw IPs; those are written to `ips.txt` for reference only.

`-ExtraDomain` adds download sites the catalogue only lists as a website — it has `*.net.anydesk.com` but not
`anydesk.com`. `-ExcludeTool` and `-AllowDomain` leave a tool out entirely (TeamViewer, AnyDesk, Splashtop and RustDesk are excluded by default when the generator is run on its own; the window passes its own choices: TeamViewer, AnyDesk and RustDesk on the list, Splashtop off).

Entries that are remote-access related but also legitimately used — Sophos update servers, Freshchat widgets,
Basecamp, Ninite, GoTo, Tailscale, ZeroTier, Zoho downloads — are included in the single `eset-blocked-urls.txt` file and marked optional in `url-review.csv`. Review these and remove services the client needs before import.

Two entries worth knowing about, both deliberate: `*.support.services.microsoft.com` blocks **Quick Assist** and
`*.remotedesktop.google.com` blocks **Chrome Remote Desktop**. Both are heavily abused by scammers. If a client
genuinely relies on either, drop those lines.

### HIPS path list (`Get-LolrmmHipsList`) — experimental

An earlier phase of the project. Turns the catalogue into lists of install paths for ESET's HIPS rules, matching
by path. It is read-only — it never touches ESET, runs `ecmd`, or changes a rule — and it is **not wired into
the window**.

Its limits are the reason the App Control layer exists: path rules only catch installs at known paths, so a
portable or renamed copy slips through. Wildcard path behaviour on ESET 19.2 is also unverified. Treat this as
experimental.

**Importing HIPS rules is not built.** It needs the real HIPS-rule XML for that ESET build, which was never
captured. The documented plan, if anyone wants it: add ONE rule by hand, run `ecmd /getcfg` before and after,
diff, then generate an import with a backup and rollback step. **Never guess the XML.**

### "Potentially unsafe applications"

One manual toggle, and the backstop for tools that are unsigned or previously unknown: in ESET's advanced setup,
search for `unsafe` and enable **detection of potentially unsafe applications**. ESET then flags known
remote-access tools as soon as they are saved or opened. If it flags a tool you use on purpose, open the detection
and choose **Create exclusion**.