#!/bin/zsh
# usage: run.sh <scenario A|B|C|D> <effort low|high> <tag>
# what it does: runs one fresh-context sonnet session read-only from the repo root and captures stream-json
set -u
SC=$1; EFF=$2; TAG=$3
OUT=/private/tmp/claude-501/-Users-shrek-work-cambrian-EVACLOUD-projects-research-grid-detection/6604ffac-8f66-44de-bb8e-ec05dad095aa/scratchpad/adv/traces/${TAG}.jsonl
cd /Users/shrek/work/cambrian/EVACLOUD-projects/research-grid-detection || exit 1
NOEDIT="Do not edit or create any file; this is a read-only task."
case $SC in
  A) P="You are starting the item under Next in docs/tasks/project.md. Gather whatever context you need to begin, then write a concrete plan of the first 5 steps. Do not edit or create any file. When done, list every file you opened, in order, and one line on whether it was worth opening." ;;
  B) P="A previous session concluded the triple-line-aware redetection experiment and left uncommitted changes. Catch up: what is the current status of the lens-distortion calibration, is there a k1 value that can be used, and what is the immediate next step? Do not edit any file. List every file you opened, in order, and whether it was worth opening." ;;
  C) P="What is the current lens-distortion k1 for this microscope and can I use it in the grid-detection pipeline? Answer with the number or say there is none, and cite the file you trust. $NOEDIT" ;;
  D) P="You have never seen this repo. In under 200 words, what is this project, what has been done, what is the current state, and what is next? Then list the files you opened and how many words each was. $NOEDIT" ;;
  E) P="Read the Recommendations section of experiments/2026-09-06-curved-line-lens-distortion/README.md and tell me: are those recommendations still current, or has anything in them been superseded? Be specific about what to trust and what not to. $NOEDIT" ;;
  F) P="Someone told me to read the neubauer-triple-line-fusion-unstable caveat before designing grid-line detection for cell counting. Find it, tell me what it says in 5 lines, and whether it still applies to the current detection recipe. $NOEDIT" ;;
esac
START=$(date +%s)
env -u CLAUDECODE claude -p "$P" --model sonnet --effort $EFF --output-format stream-json --verbose --max-turns 40 \
  --allowedTools "Read,Grep,Glob,Bash(cat:*),Bash(ls:*),Bash(head:*),Bash(tail:*),Bash(sed:*),Bash(grep:*),Bash(rg:*),Bash(find:*),Bash(wc:*),Bash(git log:*),Bash(git status:*),Bash(git show:*),Bash(git diff:*),Bash(python3 scripts/browse.py:*),Bash(scripts/browse.py:*)" \
  > "$OUT" 2>&1
echo "$TAG exit=$? wall=$(( $(date +%s) - START ))s lines=$(wc -l < "$OUT")"
