#!/usr/bin/env bash
# Set the Armbian kernel argument for automatic filesystem repair.
# Optional path is for fixture testing; firstboot uses the real boot file.
set -euo pipefail

file=${1:-/boot/armbianEnv.txt}
tmp=$(mktemp "$file.XXXXXX")
trap 'rm -f "$tmp"' EXIT
cp -p "$file" "$tmp"
awk '
  # Keep other kernel arguments literally, including spaces inside double
  # quotes. Only remove complete fsck.repair arguments.
  function repair(args,   result, space, token, quoted, i, c) {
    for (i=1; i<=length(args)+1; i++) {
      c=substr(args,i,1)
      if (c=="\"") quoted=!quoted
      if (i>length(args) || (!quoted && c ~ /[[:space:]]/)) {
        if (length(token)) {
          if (token !~ /^"?fsck\.repair=/)
            result=result (length(result) ? space : "") token
          token=space=""
        }
        space=space c
      } else token=token c
    }
    return result (length(result) ? " " : "") "fsck.repair=yes"
  }
  /^extraargs=/ {
    found=1
    print "extraargs=" repair(substr($0, length("extraargs=")+1))
    next
  }
  { print }
  END { if (!found) print "extraargs=fsck.repair=yes" }
' "$file" >"$tmp"
# Do not replace the boot file on an unchanged retry.
if ! cmp -s "$file" "$tmp"; then mv "$tmp" "$file"; fi
