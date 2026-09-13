# githooks merge suite

Regression suite for the shipped git hooks (`templates/githooks/`) on merge
commits. Run it before shipping any change to `pre-commit` or
`pre-merge-commit`:

```
tests/githooks/run-merge-suite.sh        # no model calls, a few seconds
```

Exit code = number of mismatches. Four cases, expected verdict in the
runner's header comment: landing a branch that concluded an experiment
must pass (A); a run entry written into the merge commit itself, a plain
commit adding a run under a concluded README, must block (B, C); the same
commit that also flips the README back to exploring must pass (D).

## Why it exists

A merge commit stages the whole branch as new against main, so any gate
phrased as "what this commit adds" sees every notebook entry the branch
wrote beside a README that already says concluded. The reopen gate did
exactly that and blocked the first merge landing of a concluded experiment
(research-grid-detection, 2026-09-10). Two details make merges different
from ordinary commits and the suite pins both: `git merge` runs the checks
through `pre-merge-commit` before `MERGE_HEAD` exists, passing the merged
commit as a `GITHEAD_<sha>` environment variable (case A); `git commit`
completing a `--no-commit` merge has `MERGE_HEAD` and must still catch an
entry that is new to the merge itself (case B). The header of
`templates/githooks/pre-commit` states the rule: a merge commit is a
reconciliation, not a change, and a gate counts only what is new relative
to both parents, read through the `MERGED_REF` variable resolved once at
the top.
