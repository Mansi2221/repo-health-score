#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
PASS=0
FAIL=0
TOTAL=0

assert_eq() {
  TOTAL=$((TOTAL + 1))
  local desc="$1" expected="$2" actual="$3"
  if [ "$expected" = "$actual" ]; then
    PASS=$((PASS + 1))
    echo "  PASS: $desc"
  else
    FAIL=$((FAIL + 1))
    echo "  FAIL: $desc (expected '$expected', got '$actual')"
  fi
}

run_scorer() {
  local dir="$1"
  export GITHUB_OUTPUT="$dir/.github-output"
  touch "$GITHUB_OUTPUT"
  (cd "$dir" && bash "$SCRIPT_DIR/scripts/score-security.sh" 2>/dev/null) || true
  grep '^score=' "$GITHUB_OUTPUT" | cut -d= -f2
}

TMPDIR=$(mktemp -d)
trap 'rm -rf "$TMPDIR"' EXIT

echo "=== score-security.sh ==="

# Test 1: empty repo — no .gitignore, no env files, no secrets, no Dockerfile, no SECURITY.md
# Expected: no .gitignore (0) + no .env files (20) + no secrets (25) + no Dockerfile (15) + no SECURITY.md (0) = 60
echo "--- Empty repo ---"
mkdir -p "$TMPDIR/empty"
SCORE=$(run_scorer "$TMPDIR/empty")
assert_eq "empty repo scores 60" "60" "$SCORE"

# Test 2: .gitignore with .env pattern adds points
echo "--- With .gitignore ---"
mkdir -p "$TMPDIR/gitignore"
printf '.env\nnode_modules\n__pycache__\n*.pem\n*.key\n' > "$TMPDIR/gitignore/.gitignore"
SCORE=$(run_scorer "$TMPDIR/gitignore")
assert_eq "gitignore + patterns scores 85" "85" "$SCORE"

# Test 3: committed .env file reduces score
echo "--- With .env file ---"
mkdir -p "$TMPDIR/envfile"
echo "SECRET=bad" > "$TMPDIR/envfile/.env"
SCORE=$(run_scorer "$TMPDIR/envfile")
assert_eq "committed .env drops no-env points" "40" "$SCORE"

# Test 4: full secure setup
echo "--- Full secure setup ---"
mkdir -p "$TMPDIR/secure"
printf '.env\nnode_modules\n__pycache__\n*.pem\n*.key\n' > "$TMPDIR/secure/.gitignore"
echo "report to security@example.com" > "$TMPDIR/secure/SECURITY.md"
SCORE=$(run_scorer "$TMPDIR/secure")
assert_eq "full secure setup scores 100" "100" "$SCORE"

echo ""
echo "Results: $PASS/$TOTAL passed, $FAIL failed"
[ "$FAIL" -eq 0 ] || exit 1
