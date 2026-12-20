#!/bin/sh
# Countable lines per contest rules: skip blank and // comment-only lines,
# a line longer than 120 chars counts as ceil(len/120). Block comments are not used in src/.
# Usage: tools/loc.sh [dir...]   (default: src)
[ $# -eq 0 ] && set -- src
files=$(find "$@" -name '*.odin' | sort)
# shellcheck disable=SC2086  # word splitting intended; paths have no spaces
awk '
  FNR==1 { if (f) printf "%5d  %s\n", n, f; f=FILENAME; n=0 }
  { s=$0; sub(/^[ \t]+/, "", s); sub(/[ \t\r]+$/, "", s) }
  s=="" || s ~ /^\/\// { next }
  { c=int((length($0)+119)/120); n+=c; t+=c; if (c>1) printf "  long line (%d chars) %s:%d\n", length($0), FILENAME, FNR }
  END { if (f) printf "%5d  %s\n", n, f; printf "%5d  TOTAL (limit 300)\n", t }' $files /dev/null
