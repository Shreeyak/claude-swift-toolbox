# Cold-reader reports — six fresh-context readers, one file each

Method: each reader was a fresh Haiku or Sonnet agent told it was a new engineer (or, for the spine chapter, a technically literate product manager) with zero project context, allowed to open exactly the file named and nothing else, and asked what it understood, what it could not resolve, and how it would rewrite the entry. Repo under study: research-grid-detection at commit 5f5222f (docs on main, some edits uncommitted). Reports are the agents' own words, lightly trimmed.

## Reader 1 — Haiku, journal entry `2026-09-06-0659-concluded-the-curved-line-lens-distortion-calibration-experiment.md`

Self-containment score: 1/5.

Understood: "An experiment to calibrate camera lens distortion using three competing methods has concluded. The LSD (likely Line Segment Detector) method with a 'chaining' approach won and produced a specific distortion correction parameter: k1=0.1231."

Could not resolve (low confidence): what the calibration is for, what instrument, "plumb-line calibration", "eligibility gate", "radial coverage", "chaining", "codex review", "1/3 images reach enough radial coverage". Medium: LSD, EdgeDrawing, directional morphology, overlays, staged model selection. High: k1/k2, the commit hash, the CI.

Questions for a teammate: "What is this lens-distortion calibration actually for? What instrument/camera/problem does it solve?" "What is 'codex review'?" "What is the practical impact of k1=0.1231 on the system?"

Files it would open: the experiment README (guessed the path, and guessed it wrong: `...-calibration/README.md`), docs/system/lens-distortion-calibration.md, commit 55a7abc, docs/system.md.

Rewrite verdict: "Cannot rewrite to be self-contained without opening other files. The first line requires: what this calibration is for, why curved lines, what k1 is used for."

## Reader 2 — Sonnet, same journal entry

Self-containment score: 2/5.

Understood the same headline plus the process point: "automated checks weren't good enough to catch two bugs in the winning method — a human had to look at images."

Resolved more from general CV knowledge (plumb-line, k1/k2 as Brown-Conrady terms, LSD) but flagged: "never says what system or instrument this calibration serves"; "the repo name ... a name I only know from the file path, not the file contents"; "chaining is not explained at all in the file".

Its rewrite of the first line (67 words): "Concluded an experiment comparing three line-detection methods (LSD, EdgeDrawing, and directional-morphology) for calibrating a camera lens's radial distortion from images of straight lines: LSD was the only method reliable enough to use, and the team is adopting a simplified distortion correction with one coefficient (k1=0.1231, 95% confidence interval 0.117–0.125) and a fixed (not separately solved-for) image center, because too few images had enough coverage across the image radius to justify a more complex model." Still missing, by its own account: the instrument and why grid detection needs lens calibration.

## Reader 3 — Sonnet, `docs/system.md` + `docs/tasks/project.md`, asked to pick up the Next task

Self-containment score for the task entry: 2/5. "Could I start right now? No."

Reading path it would need before starting, in order: the calibration chapter, premises.md, the triple-line experiment README, `phase1_deterministic_pick.py`, `plumbline_fit.py`, caveats.md, locate the image folder. "Roughly 7 files/locations before I'd be confident; realistically 3–4."

On the one-page map: "It correctly points at the one relevant chapter ... But as a 'one-page map' I expected it to at least define or gesture at the core vocabulary used everywhere else in the task (k1/k2, r_d, LSD) or point to a glossary — instead it's a table of contents with zero definitions, so it tells me where to look, not what the words mean."

Unresolved from the task entry: r_d, "identifiable", "staged rule", "chain count", "field-of-view circle", why 2592x1944 images cannot be pooled, where `plumbline_fit.py` lives, "the calibration used 3 hand-picked ones" (which run, which criteria).

Its rewrite kept the entry at 6 lines and added exactly one pointer sentence and one expansion per term; it marked two guesses: the dataset location and whether the chapter defines the terms.

## Reader 4 — Haiku, `docs/caveats.md`

Self-containment score: 3/5 (per entry: 5, 4, 2, 2).

Live-or-fixed judgments: entry 1 live, entry 2 fixed, entry 3 "PARTIALLY FIXED", entry 4 live. Entry 3's status took the most work.

On the Validity ladder: "Hurt. ... A reader finishes Mechanism thinking 'this is broken' and has just absorbed the reasoning for why. Then Retracted reveals the fix already exists. This forces re-reading Mechanism with the retroactive knowledge that much of it is now outdated. The ladder structure puts current explanation ABOVE the update that revises it." And on entry 2: "'Retracted: none — this is the first and only reading of this mechanism. The fix...' uses 'Retracted' to mean 'here's the fix'."

Number collision it could not reconcile: entry 3's post-trim RMS 0.80 -> 0.57px versus entry 4's "superseded fused detector's 0.98px / 2.03px". (These are different residual definitions — Huber-weighted vs raw — which the caveat does not say; the calibration chapter does.)

Its 120-word rewrite of entry 3 invented an action ("A full radial+tangential optical model or edge-masking [?] is needed") because the entry states no next step; it marked the guess.

## Reader 5 — Sonnet, experiment README `2026-09-06-curved-line-lens-distortion/README.md`

Self-containment 4/5; speed-to-current-truth 5/5 (the front-matter verdict says SUPERSEDED in the first 45 words).

Internal consistency: "three different words — 'Final,' 'current best, provisional,' 'superseded' — describe the same number in four places ... A reader stopping at Findings or Recommendations alone could walk away thinking 0.1231 is still usable." (Recommendations still say "use ... k1=0.1231 ... as the current best, PROVISIONAL".)

Record vs truth: "Findings, Dead ends & ruled out, and the run-numbered narrative read as a chronological record ... the Recommendations section explicitly hands off current truth to docs/system/lens-distortion-calibration.md ... this README is not itself the final authority — it's closer to a lab notebook than a live spec."

Unresolved: r_d, TLS, MAD, codex, fable; "Huber" is cited in the chapter but absent from the README.

Proposed a 150-word "read this first" block: verdict, do-not-use warning, where the live number lives, "skip the rest unless".

## Reader 6 — Haiku, notebook entry `run004-lsd-chaining-fixes.md`

Self-containment 2/5. First line "stands alone reasonably well."

Evidence vs narrative: "~35-40% is cuttable without losing the core finding" (the mechanism walk-throughs); must-keep: commands, paths, thresholds (3°/15°/3-8px), k1 0.1228 -> 0.1231.

One extra file it would open: the run003 entry, for the baseline the delta is measured against.

## Reader 7 — Sonnet as a product manager, spine chapter `docs/system/lens-distortion-calibration.md`

Scores: manager wanting status 3/5; engineer reusing the method 4/5; engineer wanting to know why past numbers were wrong 5/5.

Where the answer is: "**There is no k1 value to use.** — 7 words. It sits immediately under the heading ... paragraph 2." But: "the opening paragraph is misleading by omission. It describes the whole pipeline in confident, present-tense, settled language ... Read alone, it sounds like a working, in-production calibration."

Mechanism vs history share: "~40% mechanism/current, ~60% history/retracted" — the LSD bake-off section, the run007 retraction, the closed-loop history, the review post-mortem, and the "FIXED — kept here because" limitation bullet.

Its 100-word top block: what it measures, "Status: not usable today", the bug is fixed but the refit fails validation, what unblocks it. One guess marked: whether triple-line fusion was a bug or an inherent limitation.
