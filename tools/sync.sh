#!/usr/bin/env bash
# Regenerates data.js from the live GitHub API, keeping the editorial layer in curation.json.
#
#   ./tools/sync.sh            # public gists only (safe default)
#   ./tools/sync.sh --all      # include secret gists too — they stop being secret once published
#
# Needs: gh (authenticated) and jq.
set -euo pipefail

USER=valtoni
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
INCLUDE_SECRET=0
[[ "${1:-}" == "--all" ]] && INCLUDE_SECRET=1

command -v gh >/dev/null || { echo "gh not found"; exit 1; }
command -v jq >/dev/null || { echo "jq not found"; exit 1; }

tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT

echo "→ fetching repositories"
gh api "users/$USER/repos?per_page=100" --paginate | jq -s "add" > "$tmp/repos.json"

echo "→ fetching gists"
gh api "users/$USER/gists?per_page=100" --paginate | jq -s "add" > "$tmp/gists.json"

secret=$(jq '[.[] | select(.public == false)] | length' "$tmp/gists.json")
if [[ "$secret" -gt 0 ]]; then
  echo
  echo "  ⚠  $secret secret gist(s) in the response:"
  jq -r '.[] | select(.public == false) | "     · " + (.files|keys|join(",")) + "  — " + (.description // "no description")' "$tmp/gists.json"
  if [[ "$INCLUDE_SECRET" -eq 0 ]]; then
    echo "     excluded. Run with --all to publish them anyway."
  else
    echo "     INCLUDED — they will be linked from a public page."
  fi
  echo
fi

jq -n \
  --slurpfile repos "$tmp/repos.json" \
  --slurpfile gists "$tmp/gists.json" \
  --slurpfile cur "$ROOT/curation.json" \
  --arg user "$USER" \
  --argjson keepSecret "$INCLUDE_SECRET" '
  ($cur[0]) as $c
  | ([$repos[0][] | select(.fork == false) | . as $r
      | ($c.repos[$r.name] // {tier:3, desc:($r.description // ""), tags:[], lang:($r.language // ""), rank:99}) as $e
      | {name: $r.name,
         year: ($r.pushed_at[0:4] | tonumber),
         updated: $r.pushed_at[0:10],
         lang: (if ($e.lang // "") != "" then $e.lang else ($r.language // "") end),
         desc: (if ($e.desc // "") != "" then $e.desc else ($r.description // "") end),
         tier: ($e.tier // 3),
         tags: ($e.tags // []),
         rank: ($e.rank // 99),
         stars: $r.stargazers_count}]
     | sort_by(.tier, .rank, -.year)) as $R
  | ([$gists[0][] | select($keepSecret == 1 or .public == true) | . as $g
      | ($g.files | keys | .[0]) as $f
      | ($c.gists[$f] // {cat:"misc", desc:($g.description // ""), pinned:false}) as $e
      | {file: $f,
         files: ($g.files | keys),
         date: $g.created_at[0:10],
         year: ($g.created_at[0:4] | tonumber),
         desc: (if ($e.desc // "") != "" then $e.desc else ($g.description // "") end),
         cat: ($e.cat // "misc"),
         pinned: ($e.pinned // false),
         id: $g.id}]
     | sort_by(.date) | reverse) as $G
  | {profile: {login: $user, name: "Valtoni Boaventura", location: "Québec, QC",
               since: 2012, repos: ($R|length), gists: ($G|length),
               forks: ([$repos[0][] | select(.fork)] | length)},
     strata: [range(2012; 2027) | . as $y
              | {y: $y,
                 g: ([$G[] | select(.year == $y)] | length),
                 r: ([$R[] | select(.year == $y)] | length)}],
     repos: $R,
     gists: $G}
  ' > "$tmp/data.json"

{ printf 'window.ARCHIVE = '; cat "$tmp/data.json"; printf ';\n'; } > "$ROOT/data.js"

echo "✓ data.js written"
jq -r '"  repos: \(.repos|length)   gists: \(.gists|length)   forks ignored: \(.profile.forks)"' "$tmp/data.json"
echo
echo "Repos with no curated description (they fall back to the GitHub one-liner):"
jq -r '.repos[] | select(.desc == "") | "  · " + .name' "$tmp/data.json"
