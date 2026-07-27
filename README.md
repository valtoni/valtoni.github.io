# valtoni.github.io

Public archive of 27 repositories and 64 snippets, 2012–2026.

## Publish

```bash
gh repo create valtoni.github.io --public --source=. --push
```

Then **Settings → Pages → Source: Deploy from a branch → `main` / `(root)`**.
Live at `https://valtoni.github.io` in a minute or two. No build step, no Jekyll —
it is three files and a shell script.

To preview locally, open `index.html` directly, or:

```bash
python3 -m http.server 8000
```

## How it works

| File | Role |
|---|---|
| `index.html` | The whole page — markup, styles and behaviour. No dependencies except the webfonts. |
| `data.js` | Every project and snippet, as `window.ARCHIVE`. Generated. |
| `curation.json` | The editorial layer: which tier a repo sits in, the rewritten descriptions, snippet categories, and which snippets are pinned. **This is the file you edit.** |
| `tools/sync.sh` | Pulls live data from the GitHub API, merges `curation.json` into it, rewrites `data.js`. |

Adding a repo or a gist on GitHub and re-running `sync.sh` is enough — it will appear,
in tier 3, with its GitHub description. Promote it by adding an entry to `curation.json`.

```bash
./tools/sync.sh          # public gists only
./tools/sync.sh --all    # include secret gists as well
```

### Secret gists

`sync.sh` excludes gists marked `public: false` and prints them so you can decide.
The profile counter currently shows 56 public gists while the API returns 64 — run
`sync.sh` once and it will tell you exactly which ones are secret.

### Gist links

The version of `data.js` shipped here has no gist IDs, so snippet links fall back to a
gist search. The first `sync.sh` run fills in real IDs and the links become direct.

## Design notes

The organising idea is that this is a *logbook*, not a product portfolio — so the page is
built around time rather than around categories.

**The strata bar** in the hero is the signature element: one column per year from 2012 to
2026, height proportional to what was published that year, split into snippets (petrol)
and repositories (brass). It is real data, not decoration — 2018 was a ten-snippet year,
2017 produced one, 2025 and 2026 are when the repositories come back. Clicking a column
filters every section below it.

For repositories the year is the **last push**, not creation: in an archive view, when
something was last alive says more than when it started. Gists use creation date.

**Palette** — cool paper `#E7EAE5`, ink `#131A17`, oxide petrol `#1E4C5C` for structure,
brass `#A67C1E` used only for repository segments and pinned markers.

**Type** — Bricolage Grotesque for display, IBM Plex Sans for body, IBM Plex Mono for
anything that is data: years, filenames, counts. Filenames are content here, so they are
set in mono on purpose.

**Languages** — EN / PT / FR toggle covers the page's own copy. Project and snippet
descriptions stay in English, since that is how they are written on GitHub.

## Before publishing

Five repositories carry the page, and two of them are thin on the GitHub side:

- `java-modern-concurrency` — 184-byte README
- `file-scanner` — 61-byte README, and it is the only repo with a star
- `javascan` — the README promises a download that was never published
- `hashpreimage`, `javahistory`, `perceptron`, `distributed-command`, `cs_healthcheck`,
  `utserver`, `choco-gaphor`, `TwitterDesktop` and others have no README at all

The page will send people to those repos. Worth a pass first.
