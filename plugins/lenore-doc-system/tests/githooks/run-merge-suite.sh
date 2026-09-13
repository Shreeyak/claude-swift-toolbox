#!/usr/bin/env bash
# usage: tests/githooks/run-merge-suite.sh [scratch-dir]
# what it does: exercises the shipped git hooks (templates/githooks/) on merge
# commits in a throwaway repo. A merge commit stages the whole branch as new
# against main, so every "what does this commit add" gate must skip what the
# merged branch already committed and gated, and still catch what is new to
# the merge itself. Four cases; exit code = number of mismatches. No model
# calls, runs in a few seconds.
#
#   A  landing a branch that concluded an experiment (run entries + concluded
#      README) with `git merge --no-ff`                         -> must PASS
#   B  a run entry written INTO the merge commit (merge --no-commit, then add
#      an entry under the concluded README, then `git commit`)   -> must BLOCK
#   C  a plain commit adding a run entry under a concluded README -> must BLOCK
#   D  the same commit that also flips the README back to exploring -> must PASS
set -uo pipefail

here=$(cd "$(dirname "$0")" && pwd)
plugin_root=$(cd "$here/../.." && pwd)
hooks_src="${LENORE_HOOKS_SRC:-$plugin_root/templates/githooks}"   # override to run the suite against another hook set
scratch="${1:-$(mktemp -d)}/githooks-merge-suite"

rm -rf "$scratch"; mkdir -p "$scratch"; cd "$scratch"
git init -q -b main
git config user.email suite@example.com
git config user.name suite
git config merge.ff false
git config lenore.commitlint false
mkdir -p .githooks
cp "$hooks_src"/* .githooks/
chmod +x .githooks/*
git config core.hooksPath .githooks

exp=experiments/2026-08-01-masked-ncc
mkdir -p docs/{journal,notes,bugs,tasks} "$exp/notebook"
printf 'docs-system: lenore-v1 (tier 1)\n' > CLAUDE.md
echo placeholder > docs/CLAUDE.md

readme_exploring() {
  cat > "$exp/README.md" <<'EOF'
---
status: exploring
question: does masking the correlation window to the segmented target improve alignment accuracy?
---
# Masked NCC vs unmasked baseline

## Question
Does masking the correlation window improve alignment accuracy?

---
History: notebook/ — catch up with `cat notebook/*.md`
EOF
}

readme_concluded() {
  cat > "$exp/README.md" <<'EOF'
---
status: concluded
question: does masking the correlation window to the segmented target improve alignment accuracy?
verdict: Masked NCC beats the unmasked baseline (2.1px vs 5.8px mean error) and is the production default at window 64.
concluded: 2026-08-10
---
# Masked NCC vs unmasked baseline

## Question
Does masking the correlation window improve alignment accuracy?

## Findings
Masked NCC at window 64 gives 2.1px mean error vs 5.8px unmasked (run002).

---
History: notebook/ — catch up with `cat notebook/*.md`
EOF
}

run_entry() {  # run_entry <NNN> <slug> <date>
  cat > "$exp/notebook/run$1-$2.md" <<EOF
# run$1-$2 — $3
Masked NCC at window 64 gives 2.1px mean error against 5.8px for the unmasked baseline on the 12-clip set.

command: python compare.py --mask --window 64
commit:  abc1234
inputs:  data/clips (12 clips)
outputs: data/out/run$1-$2/

## What happened
The masked window was run on all 12 clips and scored against the hand
alignment; the unmasked baseline was re-run on the same clips.

## Interpretation
The win is stable across clips, so the mask goes to the production default.
EOF
}

journal_entry() {  # journal_entry <file-stem>
  cat > "docs/journal/$1.md" <<'EOF'
Concluded the masked-ncc experiment: masked NCC beats the unmasked baseline, 2.1px against 5.8px, and becomes the production default at window 64.

Two runs settled it (run001, run002); nothing else was tried.
EOF
}

readme_exploring
run_entry 001 baseline 2026-08-02
git add -A && git commit -qm "init: experiment exploring with run001" || { echo "fixture init failed"; exit 99; }

fails=0
report() {  # report <case> <expected> <actual>
  if [ "$2" = "$3" ]; then echo "  $1: $3 (expected $2) ok"; else echo "  $1: $3 (expected $2) MISMATCH"; fails=$((fails + 1)); fi
}

echo "githooks merge suite in $scratch"

# --- A: land a branch that concluded the experiment --------------------------
git checkout -q -b feature/conclude
run_entry 002 masked 2026-08-05
git add -A && git commit -qm "run002: masked window" || { echo "  A: branch commit of run002 failed (fixture)"; fails=$((fails + 1)); }
readme_concluded
journal_entry 2026-08-10-1200-masked-ncc-concluded
git add -A && git commit -qm "conclude masked-ncc" || { echo "  A: concluding commit failed (fixture)"; fails=$((fails + 1)); }
git checkout -q main
if git merge -q --no-ff feature/conclude -m "merge feature/conclude" >/dev/null 2>"$scratch/A.err"; then actual=PASS; else actual=BLOCK; git merge --abort 2>/dev/null; fi
report "A landing a concluded experiment by merge" PASS "$actual"
if [ "$actual" = BLOCK ]; then
  sed 's/^/      /' "$scratch/A.err" | head -8
  echo "  B, C, D skipped: they run on main after A has landed the concluded README"
  echo "mismatches: $fails"
  exit "$fails"
fi

# --- B: an entry written into the merge commit itself ------------------------
git checkout -q -b feature/note
printf 'A note filed on a side branch, nothing to do with the experiment.\n\nBody of the note.\n' > docs/notes/2026-08-11-side-note.md
git add -A && git commit -qm "note on a side branch" || { echo "  B: side-branch commit failed (fixture)"; fails=$((fails + 1)); }
git checkout -q main
git merge -q --no-ff --no-commit feature/note >/dev/null 2>&1
run_entry 003 sneaked 2026-08-12
git add -A
if git commit -qm "merge feature/note (with a run entry sneaked in)" >/dev/null 2>"$scratch/B.err"; then actual=PASS; else actual=BLOCK; fi
report "B run entry new to the merge commit under a concluded README" BLOCK "$actual"
[ "$actual" = PASS ] && git reset -q --hard HEAD~1
git merge --abort 2>/dev/null; git reset -q --hard HEAD; git clean -qfd

# --- C: a plain commit adding a run under the concluded README ---------------
run_entry 003 late 2026-08-12
git add -A
if git commit -qm "run003 under a concluded README" >/dev/null 2>"$scratch/C.err"; then actual=PASS; else actual=BLOCK; fi
report "C plain commit adding a run under a concluded README" BLOCK "$actual"
[ "$actual" = PASS ] && git reset -q --hard HEAD~1
git reset -q --hard HEAD; git clean -qfd

# --- D: the same, with the README reopened in the same commit ----------------
run_entry 003 late 2026-08-12
readme_exploring
git add -A
if git commit -qm "run003 and reopen the experiment" >/dev/null 2>"$scratch/D.err"; then actual=PASS; else actual=BLOCK; fi
report "D run entry plus status back to exploring in one commit" PASS "$actual"
[ "$actual" = BLOCK ] && sed 's/^/      /' "$scratch/D.err" | head -8

echo "mismatches: $fails"
exit "$fails"
