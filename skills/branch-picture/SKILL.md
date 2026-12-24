---
name: branch-picture
description: Draw what a git branch built or changed as an archify page with a clickable diagram and nine plain-word status cards, for deciding whether to finish, merge or drop it. Use only when the user types /branch-picture or asks for a picture of a branch.
argument-hint: "[branch] [base]"
disable-model-invocation: true
---

# Branch picture

Arguments: `$ARGUMENTS`. The first is the branch, the second is the base.

- No branch given: use the current branch.
- No base given: use `main`. If the repository has no `main`, ask which base to use.
- The branch and the base are the same: ask which commits to draw.

The reader does not read code. Use plain words on every box and card, and explain a technical term where it first appears.

## Before drawing

1. Work from git, not from the files in the current folder, when that folder has uncommitted deletions or another branch checked out. Say which commit you drew.
2. Do not build, run or change anything in the project. The only files you create are the archify page and its data.

## Draw

Use the archify skill. If it is missing or fails, say so in the first line of your reply and stop.

Draw the parts of the app that the branch touches compared with the base, with an inner page for the main part. Mark each box new, changed, removed or unchanged with archify's own change marks, so that the box colour and the legend show the mark. Its guide for drawing a branch change (`references/pr-review.md` in the archify skill) says how; a word typed on the box is not enough. Check each mark against git: a box is new only when the base had no such behaviour, not when a line in it is new.

Under the diagram add nine cards. Take each from git, the task and plan files, the notes in the repository, and the settings as they stand at the end of the branch. Never take a setting from a commit title. Write "not found" where the repository does not say.

1. **Purpose**: what the work is for, and whether the app as set up now achieves it. If something elsewhere in the app still prevents it, say what.
2. **On by default**: every behaviour the work switches on or changes by default, and what it adds that is off or unused. For each, say whether any note, review or task advises against it.
3. **Unfinished**: open tasks, anything approved but not built, ticked tasks that were not built, and whether the work is already in the base.
4. **Risky**: what could go wrong for a person using the app or for whoever merges this.
5. **Tested**: the last full test run on record and whether code changed after it; what was tried on a real device, with dates; what was never run. State that you ran nothing yourself.
6. **Left in by mistake**: debug switches, temporary overrides, unused code and stale notes.
7. **Against the base today**: how many commits the base has moved since the branch left it, and whether a trial merge is clean. Use `git merge-tree`, which changes no files.
8. **Can be taken alone**: which change, if any, can be merged without the rest, and how you checked.
9. **Size and backup**: lines of app code against tests, documents and experiments. Say whether the repository has a remote and whether this branch is on it. In a clone of a local folder, the remote is that folder and does not count as a backup.

## Reply

Give the command that opens the page, then at most ten short lines:

- your recommendation: finish, merge, take a part, or drop
- what a person using the app would notice
- the one or two things most likely to go wrong
- what you could not confirm
- the next step
