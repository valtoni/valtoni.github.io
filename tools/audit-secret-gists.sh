#!/usr/bin/env bash
# Dumps every secret gist and flags credential-shaped strings, so you can decide what to
# sanitise before making any of them public. Making a gist public cannot be undone.
#
#   ./tools/audit-secret-gists.sh            # audit
#   ./tools/audit-secret-gists.sh --keep     # also leave the full dump on disk to read
#
# Needs: gh (authenticated) and jq.
set -euo pipefail

USER=valtoni
KEEP=0
[[ "${1:-}" == "--keep" ]] && KEEP=1

command -v gh >/dev/null || { echo "gh not found"; exit 1; }
command -v jq >/dev/null || { echo "jq not found"; exit 1; }

out="$(mktemp -d)"
[[ "$KEEP" -eq 1 ]] && out="./secret-gists-audit" && mkdir -p "$out"

echo "→ listing secret gists"
gh api "users/$USER/gists?per_page=100" --paginate | jq -s 'add' \
  | jq -r '.[] | select(.public == false) | .id + "\t" + (.files|keys|join(","))' > "$out/index.tsv"

n=$(wc -l < "$out/index.tsv" | tr -d ' ')
echo "  $n secret gist(s)"
echo

# Patterns worth a human look. Deliberately noisy — false positives are cheap here,
# a missed credential is not.
#
# The keyword group deliberately requires NO '=' or ':' after it. An earlier version did,
# and sailed straight past a real 'password secretpass' line in a tgt iscsi.conf, where the
# separator is a space. Keyword alone, always.
PAT='(pass(word|wd)?|user(name)?|secret|token|api[_-]?key|credential|incominguser|outgoinguser)|'
PAT+='BEGIN [A-Z ]*PRIVATE KEY|'
PAT+='AKIA[0-9A-Z]{16}|ghp_[A-Za-z0-9]{20,}|hvs\.[A-Za-z0-9]{20,}|'
PAT+='-----BEGIN|'
PAT+='[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}|'
PAT+='[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}|'
PAT+='iqn\.[0-9]{4}-[0-9]{2}|'
PAT+='[0-9]{12}'

flagged=0
while IFS=$'\t' read -r id files; do
  dump="$out/$id.txt"
  gh api "gists/$id" --jq '.files[] | "───── " + .filename + " ─────\n" + .content' > "$dump"
  hits=$(grep -nEi "$PAT" "$dump" || true)
  if [[ -n "$hits" ]]; then
    flagged=$((flagged+1))
    echo "⚠  $files"
    echo "   https://gist.github.com/$USER/$id"
    echo "$hits" | head -20 | sed 's/^/     /'
    c=$(echo "$hits" | wc -l | tr -d ' ')
    [[ "$c" -gt 20 ]] && echo "     … $((c-20)) more line(s)"
    echo
  else
    echo "·  $files — nothing flagged"
    echo "   https://gist.github.com/$USER/$id"
    echo
  fi
done < "$out/index.tsv"

echo "─────────────────────────────────────────────"
echo "$flagged of $n flagged for review."
echo
echo "IP addresses, e-mails and hostnames are flagged too — most will be harmless"
echo "examples. Read them, don't just count them."
echo
if [[ "$KEEP" -eq 1 ]]; then
  echo "Full dump kept in $out/  (add it to .gitignore, do not commit)"
else
  echo "Re-run with --keep to read the full contents."
  rm -rf "$out"
fi
echo
echo "Anything real that you find is already exposed to whoever has the URL —"
echo "secret gists are unlisted, not private. Rotate it, don't just delete the gist."
echo
echo "When a gist is clean: open it, Edit, change visibility to public, then re-run"
echo "./tools/sync.sh — no --all needed once they are genuinely public."
