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
  (cd "$dir" && bash "$SCRIPT_DIR/scripts/score-tests.sh" 2>/dev/null) || true
  grep '^score=' "$GITHUB_OUTPUT" | cut -d= -f2
}

TMPDIR=$(mktemp -d)
trap 'rm -rf "$TMPDIR"' EXIT

echo "=== score-tests.sh ==="

# Test 1: empty repo scores 0
echo "--- Empty repo ---"
mkdir -p "$TMPDIR/empty"
SCORE=$(run_scorer "$TMPDIR/empty")
assert_eq "empty repo scores 0" "0" "$SCORE"

# Test 2: test directory adds 30
echo "--- Test directory only ---"
mkdir -p "$TMPDIR/testdir/tests"
SCORE=$(run_scorer "$TMPDIR/testdir")
assert_eq "test dir scores 30" "30" "$SCORE"

# Test 3: test directory + test files adds 50
echo "--- Test dir + test files ---"
mkdir -p "$TMPDIR/withfiles/tests"
touch "$TMPDIR/withfiles/tests/test_main.py"
SCORE=$(run_scorer "$TMPDIR/withfiles")
assert_eq "test dir + files scores 50" "50" "$SCORE"

# Test 4: test dir + files + CI test step adds 75
echo "--- With CI test step ---"
mkdir -p "$TMPDIR/withci/tests" "$TMPDIR/withci/.github/workflows"
touch "$TMPDIR/withci/tests/test_main.py"
echo "run: pytest" > "$TMPDIR/withci/.github/workflows/ci.yml"
SCORE=$(run_scorer "$TMPDIR/withci")
assert_eq "dir + files + CI scores 75" "75" "$SCORE"

# Test 5: full setup scores 100
echo "--- Full setup ---"
mkdir -p "$TMPDIR/full/tests" "$TMPDIR/full/.github/workflows"
touch "$TMPDIR/full/tests/test_main.py"
echo "run: pytest" > "$TMPDIR/full/.github/workflows/ci.yml"
touch "$TMPDIR/full/pyproject.toml"
SCORE=$(run_scorer "$TMPDIR/full")
assert_eq "full setup scores 100" "100" "$SCORE"

echo ""
echo "Results: $PASS/$TOTAL passed, $FAIL failed"
[ "$FAIL" -eq 0 ] || exit 1
