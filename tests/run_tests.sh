#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-or-later
set -u
cd "$(dirname "$0")/.." || exit 2
P=0; F=0
fail() { echo "FAIL  $*"; F=$((F+1)); }
chk() { if eval "$2" >/dev/null 2>&1; then P=$((P+1)); else fail "$1"; fi; }
mapfile -d '' -t FILES < <(git -c core.quotepath=false ls-files -z --cached --others --exclude-standard 2>/dev/null | sort -z)
# 1. manifest: one assertion per line
n=$(wc -l < MD5SUMS.txt | tr -d ' ')
if md5sum -c --quiet MD5SUMS.txt >/dev/null 2>&1; then P=$((P+n)); echo "ok  MD5SUMS.txt: $n assertions"; else fail "MD5SUMS.txt"; fi
# 2. SPDX coverage: header or .reuse/dep5
mapfile -t DEPCOV < <(python3 scripts/spdx_dep5.py .reuse/dep5 "${FILES[@]}")
in_dep() { local x; for x in "${DEPCOV[@]:-}"; do [ "$x" = "$1" ] && return 0; done; return 1; }
hs=0; hd=0
for f in "${FILES[@]}"; do
  case "$f" in *.patch|*.diff|*.itb|*.png|*.ko|*.bin|*.gz) continue;; esac
  if grep -q "SPDX-License-Identifier" "$f" 2>/dev/null; then hs=$((hs+1)); P=$((P+1))
  elif in_dep "$f"; then hd=$((hd+1)); P=$((P+1))
  else fail "missing SPDX/dep5: $f"; fi
done
echo "ok  SPDX coverage: $hs header + $hd dep5 = $((hs+hd)) files"
# 3. privacy
PAT='(223\.166\.[0-9]+\.[0-9]+|139\.226\.[0-9]+\.[0-9]+|2408:[0-9a-f]{4}:[0-9a-f]{4}:|f8:de:73:6b:22:85|f8:58:28:b8:3a|([Ll][Oo][Ii][Dd]|逻辑 ?ID)[^0-9]{0,24}137975|137975[^0-9]{0,12}(LOID|逻辑))'
for f in "${FILES[@]}"; do
  case "$f" in *.patch|*.diff) P=$((P+1)); continue;; esac
  case "$f" in scripts/check_cleanroom.sh|tests/run_tests.sh|scripts/cleanroom.env|LICENSE|THIRD-PARTY.md) continue;; esac
  if LC_ALL=C grep -nE "$PAT" "$f" >/dev/null 2>&1; then fail "privacy hit: $f"; else P=$((P+1)); fi
done
# 4. syntax
have_node=0; command -v node >/dev/null 2>&1 && have_node=1
for f in "${FILES[@]}"; do
  case "$f" in
    *.sh) if bash -n "$f" 2>/dev/null; then P=$((P+1)); else fail "bash -n: $f"; fi;;
    *.js) if [ "$have_node" = 1 ]; then if node --check "$f" 2>/dev/null; then P=$((P+1)); else fail "node: $f"; fi; fi;;
    *.json) if python3 -m json.tool "$f" >/dev/null 2>&1; then P=$((P+1)); else fail "json: $f"; fi;;
  esac
done
for f in "02-自建组件/root/etc/init.d/led-panel" "02-自建组件/root/etc/init.d/rpcd-luci-watch" "02-自建组件/root/usr/sbin/led-panel-scan" "02-自建组件/root/usr/sbin/mesh-ctl" "02-自建组件/root/etc/uci-defaults/97-zte-lan1-led" "02-自建组件/root/etc/uci-defaults/98-zte-wireless-cleanup" "02-自建组件/root/etc/uci-defaults/99-zte-fix-rpcd-ucode-perms"; do
  if bash -n "$f" 2>/dev/null; then P=$((P+1)); else fail "bash -n (extensionless): $f"; fi
done
# 5. governance
chk "contract >= 12 static asserts" '[ $(grep -c "_Static_assert" tests/contract/contract_abi.c) -ge 12 ]'
chk "contract compiles" 'gcc -std=c11 -Werror -c tests/contract/contract_abi.c -o /tmp/f7615_contract.o'
chk "LICENSE" '[ -s LICENSE ]'
chk "LICENSE GPL-2.0-or-later" 'grep -q "GPL-2.0-or-later" LICENSE'
chk "LICENSE CC-BY-SA-4.0" 'grep -q "CC-BY-SA-4.0" LICENSE'
chk "THIRD-PARTY.md" '[ -s THIRD-PARTY.md ]'
chk "README SPDX header" 'head -1 README.md | grep -q SPDX-License-Identifier'
chk "README links ZTE firmware repo" 'grep -q "github.com/pwrt2010g/ZTE-F7615uv3b--Wrt" README.md'
chk "README mentions v30 release covering v29+v30" 'grep -q "含 v29 + v30" README.md'
chk "README mentions sha256sums.txt" 'grep -q "sha256sums.txt" README.md'
chk "README mentions v31/v32/v33" 'grep -q "v33" README.md && grep -q "v32" README.md && grep -q "v31" README.md'
chk "README does not claim a separate v29 release" '! grep -q "v29 : 独立 Release\|v29 Release" README.md'
chk "README mentions 104-mgmt-txpwr-decl rename" 'grep -q "104-mgmt-txpwr-decl" README.md'
chk "104 patch exists" '[ -s "01-补丁/01-mtwifi驱动/104-mgmt-txpwr-decl.patch" ]'
chk "old 100-mgmt patch removed" '[ ! -e "01-补丁/01-mtwifi驱动/100-mgmt-txpwr-decl.patch" ]'
chk "00-README updated to 104" 'grep -q "104-mgmt-txpwr-decl.patch" "01-补丁/00-README-补丁说明.md"'
chk "patch prefixes unique in mtwifi dir" '(ls "01-补丁/01-mtwifi驱动" | cut -d- -f1 | sort | uniq -d | grep -q . && exit 1; exit 0)'
chk "patch filenames unique repo-wide" '(for d in $(find "01-补丁" -type d); do ls "$d" | grep "\.patch$" | sort | uniq -d | grep -q . && exit 1; done; exit 0)'
chk "version log notes v30 release carries v29+v30" 'grep -q "v29 + v30\|v29 + v30" 04-版本记录/版本迭代记录.md'
chk "version log mentions 104 rename" 'grep -q "104-mgmt-txpwr-decl" 04-版本记录/版本迭代记录.md'
chk "cleanroom script executable" '[ -x scripts/check_cleanroom.sh ]'
chk "workflow present" '[ -s .github/workflows/gate.yml ]'
chk "no firmware binaries tracked" '[ -z "$(git ls-files | grep -E "\.(itb|bin|ko|so)$")" ]'
chk "unit test present" '[ -s tests/unit/test_ppe_ib1.c ]'
if [ -f tests/unit/test_ppe_ib1.c ]; then
  if gcc -std=c11 -O2 -Wall -Wextra -Werror tests/unit/test_ppe_ib1.c -o /tmp/unit_ppe 2>/dev/null && out=$(/tmp/unit_ppe); then
    u=$(echo "$out" | sed -n 's/.*PASS=\([0-9]*\).*/\1/p'); P=$((P+u)); echo "ok  unit test: $u assertions"
  else fail "unit test"; fi
fi
chk "dep5 present" '[ -s .reuse/dep5 ]'
chk "spdx_dep5.py executable" '[ -x scripts/spdx_dep5.py ]'
echo "RESULT: PASS=$P FAIL=$F"
[ "$F" -eq 0 ]
