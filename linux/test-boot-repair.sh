#!/usr/bin/env bash
# Offline fixture tests: never touch /boot or any site files.
set -euo pipefail
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)
t=$(mktemp -d)
trap 'rm -rf "$t"' EXIT
file=$t/armbianEnv.txt

check() {
  local name=$1 before=$2 expected=$3 inode
  printf '%s\n' "$before" >"$file"
  chmod 640 "$file"
  printf '%s\n' "$expected" >"$t/expected"
  bash "$here/image/boot-repair.sh" "$file"
  cmp "$file" "$t/expected"
  # The original file's mode must survive the atomic edit.
  [ -n "$(find "$file" -perm 640)" ]
  inode=$(ls -i "$file")
  bash "$here/image/boot-repair.sh" "$file"
  cmp "$file" "$t/expected"
  [ "$(ls -i "$file")" = "$inode" ]
  echo "PASS $name"
}

check missing $'verbosity=1\n# extraargs=example\nrootdev=UUID=test' \
  $'verbosity=1\n# extraargs=example\nrootdev=UUID=test\nextraargs=fsck.repair=yes'
check empty 'extraargs=' 'extraargs=fsck.repair=yes'
check existing 'extraargs=quiet loglevel=3' 'extraargs=quiet loglevel=3 fsck.repair=yes'
check already 'extraargs=quiet fsck.repair=yes' 'extraargs=quiet fsck.repair=yes'
check conflicts 'extraargs=fsck.repair=no quiet fsck.repair=yes loglevel=3 fsck.repair=preen' \
  'extraargs=quiet loglevel=3 fsck.repair=yes'
check similar 'extraargs=foo.fsck.repair=no nofsck.repair=no' \
  'extraargs=foo.fsck.repair=no nofsck.repair=no fsck.repair=yes'
check spacing $'extraargs=quiet\tfoo="multiple  spaces" loglevel=3  ' \
  $'extraargs=quiet\tfoo="multiple  spaces" loglevel=3 fsck.repair=yes'
check quoted 'extraargs=foo="keep fsck.repair=no here" fsck.repair="preen"' \
  'extraargs=foo="keep fsck.repair=no here" fsck.repair=yes'
check empty-value 'extraargs=quiet fsck.repair=' 'extraargs=quiet fsck.repair=yes'
echo "all boot repair tests passed"
