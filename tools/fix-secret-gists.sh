#!/usr/bin/env bash
# One-time housekeeping for the eight secret gists, then refresh the site.
#
#   ./tools/fix-secret-gists.sh
#
# Phases, each with its own confirmation:
#   1  sanitise iscsi.conf   — recreated as a NEW public gist, old one deleted
#   2  fix pokemongo Cypher  — edited in place, stays secret for now
#   3  warn on resize.sh     — edited in place, stays secret for now
#   4  visibility            — prints the URLs you must click (gh cannot do this)
#   5  verify + sync         — confirms they went public, rebuilds data.js
#
# Why phase 1 is different: editing a gist does not erase its revision history.
# The CHAP password in iscsi.conf would stay readable at /revisions forever, so that
# one is rebuilt from scratch and the original destroyed. The cost is its 2024
# creation date — it will appear in the site's timeline as today.
#
# Needs: gh (authenticated), git, jq.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
WORK="$(mktemp -d)"; trap 'rm -rf "$WORK"' EXIT

for c in gh git jq; do command -v "$c" >/dev/null || { echo "$c not found"; exit 1; }; done

# Gist IDs, from the audit run.
ID_ISCSI=0a1284bf31f9ed428f43d891aa18cdd3
ID_POKEMON=9a9b06ec8a41c5793aabdace87753c67
ID_RESIZE=3d8160e6672e596b827e280a50df0aaf
ID_LETS=f741a05c441646be7c8c16a93fa2cf4d
ID_SOFTETHER=0da0b7e5f7e97a17c6faf538f59fcc0f
ID_DEVBIT=15921c4cdc3b0bc329b200b3aae0d8db
ID_CHANGEJVM=d549898204f9334ac4ce
# setup-linux.sh (87d46a80f5370dffd0a1d9daa5742367) is deliberately left alone —
# it is a single timezone symlink and earns no place in the catalogue.

bold(){ printf '\033[1m%s\033[0m\n' "$*"; }
confirm(){ read -rp "$1 [y/N] " a; [[ "$a" == [yY] ]]; }

clone(){ # clone <id> <dir>
  git clone -q "https://gist.github.com/$1.git" "$WORK/$2"
}
push_if_approved(){ # push_if_approved <dir> <message>
  ( cd "$WORK/$1"
    if git diff --quiet; then echo "   no change needed"; return 0; fi
    echo; git --no-pager diff --color=always; echo
    if confirm "   push this?"; then
      git commit -q -am "$2" && git push -q origin HEAD && echo "   pushed"
    else echo "   skipped"; fi )
}

# ─────────────────────────────────────────────────────────── 1. iscsi.conf
bold "1. iscsi.conf — rebuild without the CHAP credentials"
echo "   The current gist contains 'incominguser iscsi-user' / 'password secretpass'."
echo "   If you ever ran that config unmodified, rotate those on the target first."
echo
if confirm "   rebuild it as a new public gist and delete the old one?"; then
  cat > "$WORK/iscsi.conf" <<'EOF'
# /etc/tgt/conf.d/iscsi.conf
<target iqn.2024-01.example.com:lun1>
backing-store /dev/sda
incominguser CHAP_USER
password CHAP_PASSWORD
outgoinguser CHAP_TARGET_USER
initiator-address 192.168.0.*
</target>
EOF
  cat > "$WORK/setup-vim1s-iscsi.sh" <<'EOF'
apt-get install open-iscsi
modprobe scsi_transport_iscsi
systemctl start iscsid.service
apt-get install tgt
cat /etc/iscsi/initiatorname.iscsi
# After editing /etc/tgt/conf.d/iscsi.conf
systemctl restart tgt
systemctl status tgt
sudo iscsiadm -m discovery -t sendtargets -p <server IP>
sudo iscsiadm -m node -o update -T iqn.2024-01.example.com:lun1 -n <server IP> -p 3260
sudo iscsiadm -m node -o login  -T iqn.2024-01.example.com:lun1 -p <server IP> -l
EOF
  new=$(gh gist create --public \
        -d "Install and use iSCSI in vim1s Khada" \
        "$WORK/iscsi.conf" "$WORK/setup-vim1s-iscsi.sh")
  echo "   new public gist: $new"
  echo
  if confirm "   delete the old secret gist $ID_ISCSI (this destroys its history)?"; then
    gh gist delete "$ID_ISCSI" --yes && echo "   deleted"
  else
    echo "   kept — the password is still readable in its revisions"
  fi
else
  echo "   skipped"
fi
echo

# ─────────────────────────────────────────────────────────── 2. pokemongo
bold "2. pokemongo-graph.neo4j — fix the Cypher"
echo "   · last block matches 'Lutador' but describes Voador's profile"
echo "   · one query walks [:MUITO_EFETIVO], a relationship that is never created"
echo "   · Gelo is declared as a type but never gets its own block"
echo
clone "$ID_POKEMON" pokemon
f="$WORK/pokemon/pokemongo-graph.neo4j"

# The duplicated Lutador block is the second one; rewrite only that occurrence.
python3 - "$f" <<'PY'
import sys, re
p = sys.argv[1]
s = open(p, encoding='utf-8').read()
s = s.replace('[:MUITO_EFETIVO]', '[:SUPER_EFETIVO]')
# second 'Lutador' source block -> Voador
hits = [m.start() for m in re.finditer(r"where a\.tipo = 'Lutador'", s)]
if len(hits) > 1:
    i = hits[-1]
    s = s[:i] + s[i:].replace("where a.tipo = 'Lutador'", "where a.tipo = 'Voador'", 1)
# Reuse the exact spelling used in the CREATE, accents and all.
def t(name):
    for cand in re.findall(r"tipo:'([^']+)'", s):
        if cand.lower().rstrip('a') == name.lower().rstrip('a') or cand.lower() == name.lower():
            return cand
    return name
if 'Gelo' not in re.findall(r"where a\.tipo = '([^']+)'", s):
    block = """

MATCH (a:Pokemon),(b:Pokemon),(c:Pokemon),(d:Pokemon),(e:Pokemon),(f:Pokemon),(g:Pokemon)
where a.tipo = '{GELO}' and b.tipo='{PLANTA}' and c.tipo='{TERRA}' and d.tipo='{VOADOR}' and e.tipo='{FOGO}' and f.tipo='{AGUA}' and g.tipo='{GELO}'
CREATE (a)-[:SUPER_EFETIVO]->(b)
CREATE (a)-[:SUPER_EFETIVO]->(c)
CREATE (a)-[:SUPER_EFETIVO]->(d)
CREATE (a)-[:POUCO_EFETIVO]->(e)
CREATE (a)-[:POUCO_EFETIVO]->(f)
CREATE (a)-[:POUCO_EFETIVO]->(g)
RETURN a, b, c, d, e, f, g
"""
    s = s.rstrip() + block.format(GELO=t('Gelo'), PLANTA=t('Planta'), TERRA=t('Terra'),
                                  VOADOR=t('Voador'), FOGO=t('Fogo'), AGUA=t('Água')) + "\n"
open(p, 'w', encoding='utf-8').write(s)
PY
push_if_approved pokemon "Fix Voador block, SUPER_EFETIVO relationship, add Gelo"
echo

# ─────────────────────────────────────────────────────────── 3. resize.sh
bold "3. resize.sh — add a warning header"
clone "$ID_RESIZE" resize
f="$WORK/resize/resize.sh"
if ! grep -q "DESTRUCTIVE" "$f"; then
  python3 - "$f" <<'PY'
import sys
p = sys.argv[1]
s = open(p, encoding='utf-8').read()
hdr = ("#!/bin/sh\n"
       "#\n"
       "# DESTRUCTIVE. These are notes, not a script. pvcreate -ff, wipefs --all and\n"
       "# mkfs.xfs -f will erase whatever is on the named device. The device paths and\n"
       "# volume group names below are from one specific machine. Read every line and\n"
       "# adapt it before running anything.\n")
s = s.replace("#!/bin/sh\n", hdr, 1) if s.startswith("#!/bin/sh") else hdr + "\n" + s
open(p, 'w', encoding='utf-8').write(s)
PY
fi
push_if_approved resize "Add warning header"
echo

# ─────────────────────────────────────────────────────────── 4. visibility
bold "4. Make them public — this part is manual"
echo "   gh cannot change gist visibility: the REST API only updates description and"
echo "   files. Open each one, Edit, switch the dropdown to public, Update."
echo "   It cannot be undone."
echo
for pair in \
  "pokemongo-graph.neo4j:$ID_POKEMON" \
  "change-jvm.sh:$ID_CHANGEJVM" \
  "installdevbit.sh:$ID_DEVBIT" \
  "softethervpn_setup.sh:$ID_SOFTETHER" \
  "lets.sh:$ID_LETS" \
  "resize.sh:$ID_RESIZE"
do
  echo "   ${pair%%:*}"
  echo "     https://gist.github.com/valtoni/${pair##*:}"
done
echo
echo "   lets.sh exposes valtoni@gmail.com and boaventura.info. No credential, but it"
echo "   is your address in plain text — skip it if you would rather not."
echo "   setup-linux.sh is not in this list on purpose."
echo
read -rp "   Press enter once you have flipped the ones you want... "
echo

# ─────────────────────────────────────────────────────────── 5. verify + sync
bold "5. Verify and rebuild the site"
gh api "users/valtoni/gists?per_page=100" --paginate | jq -s 'add' > "$WORK/g.json"
echo "   still secret:"
jq -r '.[] | select(.public==false) | "     · " + (.files|keys|join(","))' "$WORK/g.json"
echo "   now public, of the ones we touched:"
jq -r '.[] | select(.public==true) | (.files|keys|join(","))' "$WORK/g.json" \
  | grep -E 'pokemongo|change-jvm|installdevbit|softethervpn|lets\.sh|resize\.sh|iscsi' \
  | sed 's/^/     · /' || echo "     (none yet)"
echo
if confirm "   run sync.sh and rebuild data.js?"; then
  ( cd "$ROOT" && ./tools/sync.sh )
  echo
  bold "Done. Commit and push:"
  echo "   cd $ROOT && git add -A && git commit -m 'Publish six formerly secret snippets' && git push"
fi
