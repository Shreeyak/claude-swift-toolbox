# Runs added to a concluded experiment are unguarded: the status hook checks only the flip to concluded

Reported by the user from a parallel session on 2026-09-06: an experiment was concluded at 21:15 (verdict, date and journal entry all present, the hook demanded them), and at 21:23 three more runs were launched into the same directory without the status being reconsidered. The session's own diagnosis: the hook guards one direction, nothing checks the reverse, and it relied on the hook.

## Why this is the same defect as the stale README

A concluded README's `verdict:` is what agents grep first (`grep -H "^verdict:"` from CLAUDE.md, used verbatim in the sessions of `02-`). While runs are landing, that verdict is a current-truth claim that the directory's own contents are contradicting. The doc-lint-judge already has a judgment check for "a new run left contradicting its experiment's README verdict", but it is a cheap-model opinion at commit time; the contradiction here is structural and detectable without judgment.

## Where the guard belongs

Three layers, earliest first.

1. Run reservation. The run id is reserved by `mkdir data/out/<runid>` in the gitignored store, which git hooks never see, so the only gate at launch time is the CLI. `lenore-docs.py run` (or whatever reserves the id) refuses when the README says `status: concluded`, with two exits: `--reopen`, which flips status to `active`, clears `concluded:`, and appends a journal line "Reopened <experiment> because <reason>"; or start a new experiment directory with `uses:` naming the concluded one, which is what the rules already prescribe for a new question.
2. Pre-commit. Deterministic: if a README in the commit or in HEAD says `status: concluded` and the commit adds or modifies a `notebook/runNNN-*.md` whose run header date is later than `concluded:`, block with the same two exits. Cheap, no model call.
3. Status line. `untriaged-runs: N` already exists; add `runs-after-conclusion: N` so the next session sees the drift even if both gates were bypassed.

## Rule text

"`status: concluded` claims the experiment's question is answered; it does not lock the directory. Adding a run to a concluded experiment means one of two things and the writer must say which: the verdict is in doubt, so status flips to `active` and the journal records why; or the run asks a new question and belongs in a new experiment directory that names this one in `uses:`."

## Verify

Rerun the 21:23 moment: with the CLI gate in place, launching a run into a concluded experiment must fail with the two exits printed. Rerun scenario B from `02-` after a reopen; the catch-up session should report the experiment as active, not concluded.
