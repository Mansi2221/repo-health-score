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
  (cd "$dir" && bash "$SCRIPT_DIR/scripts/score-docs.sh" 2>/dev/null) || true
  grep '^score=' "$GITHUB_OUTPUT" | cut -d= -f2
}

TMPDIR=$(mktemp -d)
trap 'rm -rf "$TMPDIR"' EXIT

echo "=== score-docs.sh ==="

# Test 1: empty repo scores 0
echo "--- Empty repo ---"
mkdir -p "$TMPDIR/empty"
SCORE=$(run_scorer "$TMPDIR/empty")
assert_eq "empty repo scores 0" "0" "$SCORE"

# Test 2: large README scores 30
echo "--- Large README ---"
mkdir -p "$TMPDIR/readme"
python3 -c "print('x' * 600)" > "$TMPDIR/readme/README.md"
SCORE=$(run_scorer "$TMPDIR/readme")
assert_eq "large README scores 30" "30" "$SCORE"

# Test 3: small README scores 15
echo "--- Small README ---"
mkdir -p "$TMPDIR/small-readme"
echo "hi" > "$TMPDIR/small-readme/README.md"
SCORE=$(run_scorer "$TMPDIR/small-readme")
assert_eq "small README scores 15" "15" "$SCORE"

# Test 4: LICENSE adds 20
echo "--- LICENSE ---"
mkdir -p "$TMPDIR/licensed"
python3 -c "print('x' * 600)" > "$TMPDIR/licensed/README.md"
echo "MIT" > "$TMPDIR/licensed/LICENSE"
SCORE=$(run_scorer "$TMPDIR/licensed")
assert_eq "README + LICENSE scores 50" "50" "$SCORE"

# Test 5: full docs setup
echo "--- Full setup ---"
mkdir -p "$TMPDIR/full/docs" "$TMPDIR/full/.github"
python3 -c "print('x' * 600)" > "$TMPDIR/full/README.md"
echo "MIT" > "$TMPDIR/full/LICENSE"
echo "contribute" > "$TMPDIR/full/CONTRIBUTING.md"
echo "v1" > "$TMPDIR/full/CHANGELOG.md"
echo "code" > "$TMPDIR/full/CODE_OF_CONDUCT.md"
SCORE=$(run_scorer "$TMPDIR/full")
assert_eq "full setup scores 100" "100" "$SCORE"

echo ""
echo "Results: $PASS/$TOTAL passed, $FAIL failed"
[ "$FAIL" -eq 0 ] || exit 1
