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
| `tools/audit-secret-gists.sh` | Dumps every secret gist and flags credential-shaped strings, before you decide to publish any of them. |
| `tools/fix-secret-gists.sh` | One-time housekeeping: sanitises `iscsi.conf`, fixes the Pokémon Cypher, warns on `resize.sh`, then re-syncs. |

Adding a repo or a gist on GitHub and re-running `sync.sh` is enough — it will appear,
in tier 3, with its GitHub description. Promote it by adding an entry to `curation.json`.

```bash
./tools/sync.sh          # public gists only
./tools/sync.sh --all    # include secret gists as well
```

### Secret gists

`sync.sh` excludes gists marked `public: false` and prints them so you can decide.
Eight of the 64 are secret — that is the whole gap between the profile counter and the
API response.

Before publishing any of them, read them:

```bash
./tools/audit-secret-gists.sh --keep
```

It dumps each one and greps for passwords, private keys, AWS and GitHub tokens, IP
addresses, e-mails and iSCSI IQNs. Reading the eight turned up exactly one credential — `password secretpass` in a tgt
`iscsi.conf` — and it was missed by the first version of the pattern, which required a
`=` or `:` after the keyword. In tgt config the separator is a space. The keyword now
matches on its own.

`tools/fix-secret-gists.sh` walks the cleanup. Note that **editing a gist does not erase
its revision history**, so the iSCSI one is rebuilt as a new gist and the original
deleted; it loses its 2024 date in the timeline as a result. And **`gh` cannot change
gist visibility** — the REST API updates only description and files — so that step is a
manual click per gist.

**Making a gist public cannot be undone.** GitHub allows secret → public, never the
reverse. And a secret gist was never private to begin with — anyone with the URL can read
it — so anything you find in there should be rotated, not merely deleted.

Once a gist is genuinely public, plain `sync.sh` picks it up. `--all` exists only to
publish links to gists that are still secret, which is almost never what you want.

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
