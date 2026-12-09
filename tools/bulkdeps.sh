#!/bin/bash
# usage: bulkdeps.sh repo...  : cargo update vulnerable crates in every Cargo.lock, report versions
export PATH="$PATH:/c/Users/noruk/.cargo/bin"
for r in "$@"; do
  for lock in $(cd /f/$r && find . -name Cargo.lock -not -path '*/target/*' -not -path '*/.deps/*' -not -path '*/node_modules/*'); do
    dir=/f/$r/$(dirname $lock)
    cd "$dir" || continue
    for p in serde_json url cookie; do
      if grep -q "^name = \"$p\"" Cargo.lock; then cargo update -p $p >/dev/null 2>&1; [ $p = url ] && cargo update -p url --precise 2.5.9 >/dev/null 2>&1; [ $p = cookie ] && cargo update -p cookie --precise 0.18.3 >/dev/null 2>&1; fi
    done
    echo "$r/$lock: $(for p in serde_json url cookie; do v=$(grep -A1 "^name = \"$p\"" Cargo.lock | grep version | head -1 | tr -d ' ' ); [ -n "$v" ] && echo -n "$p $v; "; done)"
  done
done
