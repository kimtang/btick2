#!/usr/bin/env bash
set -euo pipefail

# Cross-platform Bash test runner for btick2 (Linux / macOS).
# Examples:
#   ./scripts/test.sh
#   ./scripts/test.sh --workers 4
#   ./scripts/test.sh --isolate
#   ./scripts/test.sh --mode coverage --root blib
#   ./scripts/test.sh --mode full

MODE="test"
ROOT="all"
LIB="all"
ISOLATE=0
WORKERS=0
TIMEOUT=60
Q_EXE="${Q_EXE:-}"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --mode)     MODE="$2"; shift 2 ;;
    --root)     ROOT="$2"; shift 2 ;;
    --lib)      LIB="$2"; shift 2 ;;
    --isolate)  ISOLATE=1; shift ;;
    --workers)  WORKERS="$2"; shift 2 ;;
    --timeout)  TIMEOUT="$2"; shift 2 ;;
    --q)        Q_EXE="$2"; shift 2 ;;
    -h|--help)
      echo "Usage: $0 [--mode test|coverage|bootstrap|validate|systest|full] [--root all|qlib|blib] [--lib all|a,b] [--isolate] [--workers N] [--timeout S] [--q /path/to/q]"
      exit 0
      ;;
    *) echo "Unknown argument: $1" >&2; exit 2 ;;
  esac
done

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

if [[ -z "$Q_EXE" ]]; then
  if command -v q >/dev/null 2>&1; then
    Q_EXE="$(command -v q)"
  elif [[ -n "${QHOME:-}" && -x "$QHOME/l64/q" ]]; then
    Q_EXE="$QHOME/l64/q"
  elif [[ -n "${QHOME:-}" && -x "$QHOME/m64/q" ]]; then
    Q_EXE="$QHOME/m64/q"
  else
    echo "ERROR: Could not locate q binary. Set QHOME or pass --q." >&2
    exit 1
  fi
fi

TMP_HOME="$(mktemp -d "${TMPDIR:-/tmp}/btick2_test_home_XXXXXX")"
cleanup() {
  rm -rf "$TMP_HOME"
}
trap cleanup EXIT

export btick2="$REPO_ROOT"
export btick2Home="$TMP_HOME"

cd "$REPO_ROOT"

validate_plants() {
  for pfile in "$REPO_ROOT"/plant/*.json; do
    [[ -f "$pfile" ]] || continue
    local pname
    pname="$(basename "$pfile" .json)"
    "$Q_EXE" pm2.q -repo btick2 -plant "$pname" validate -q
  done
}

if [[ "$MODE" == "bootstrap" || "$MODE" == "full" ]]; then
  echo "=== qtx bootstrap ==="
  "$Q_EXE" qlib/qtx/bootstrap.q
fi

if [[ "$MODE" == "validate" || "$MODE" == "full" ]]; then
  echo "=== plant validation ==="
  validate_plants
fi

if [[ "$MODE" == "test" || "$MODE" == "coverage" ]]; then
  ARGS=(qtx.q -repo btick2 -root "$ROOT" -lib "$LIB" -timeout "$TIMEOUT")
  if [[ "$ISOLATE" -eq 1 ]]; then
    ARGS+=(-isolate 1)
  elif [[ "$WORKERS" -gt 0 ]]; then
    ARGS+=(-workers "$WORKERS")
  fi
  ARGS+=("$MODE" all)
  echo "=== qtx $MODE (root=$ROOT, lib=$LIB, isolate=$ISOLATE, workers=$WORKERS) ==="
  "$Q_EXE" "${ARGS[@]}"
fi

if [[ "$MODE" == "full" ]]; then
  echo "=== qtx coverage all (in-process) ==="
  "$Q_EXE" qtx.q -repo btick2 -root "$ROOT" -lib "$LIB" -timeout "$TIMEOUT" coverage all

  W="$WORKERS"
  if [[ "$W" -le 0 ]]; then W=4; fi
  echo "=== qtx test all (-workers $W) ==="
  "$Q_EXE" qtx.q -repo btick2 -root "$ROOT" -lib "$LIB" -workers "$W" -timeout "$TIMEOUT" test all

  if [[ "$ISOLATE" -eq 1 ]]; then
    echo "=== qtx test all (-isolate 1) ==="
    "$Q_EXE" qtx.q -repo btick2 -root "$ROOT" -lib "$LIB" -isolate 1 -timeout "$TIMEOUT" test all
  fi
fi

if [[ "$MODE" == "systest" || "$MODE" == "full" ]]; then
  echo "=== systest (multi-process plant integration tests) ==="
  "$Q_EXE" qtx.q -config "$REPO_ROOT/systest/systest.json" -repo systest -lib "$LIB" -timeout "$TIMEOUT" test all
fi
