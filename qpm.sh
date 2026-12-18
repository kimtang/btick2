#!/usr/bin/env bash
set -euo pipefail

is_qcon=0
for arg in "$@"; do
  if [ "$arg" = "qcon" ]; then
    is_qcon=1
    break
  fi
done

if [ "$is_qcon" -eq 0 ]; then
  exec q pm2.q "$@"
fi

set +e
out="$(q pm2.q "$@" -q)"
rc=$?
set -e

if [ "$rc" -ne 0 ]; then
  printf '%s\n' "$out" | grep -v '^PM2_QCON=' >&2 || true
  exit "$rc"
fi

target="$(printf '%s\n' "$out" | sed -n 's/^PM2_QCON=//p' | tail -n 1)"
if [ -z "$target" ]; then
  echo "ERROR (qpm.sh): could not resolve qcon target" >&2
  exit 1
fi

echo "Connecting via qcon $target ..."
exec qcon "$target"
