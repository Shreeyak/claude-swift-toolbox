---
name: arch-help
description: Remind the user which tools draw or explain a codebase, a branch or a plan, and when to use each. Runs only when the user types /arch-help.
argument-hint: "[what you want to do]"
disable-model-invocation: true
---

# Architecture tools help

The user typed: `$ARGUMENTS`

If that is empty, print the guide below as it is. If it names a job, reply with the one tool that fits, the exact text to type with their branch or plan filled in, and one sentence on why. Do not run a tool, read code or draw anything until they ask.

## Guide

| You want to | Type this |
|---|---|
| Know what an agent did | "What changed on this branch? Plain words: what works, what is on by default, what is unfinished, what is risky." |
| Decide whether to finish, merge or drop a branch | `/branch-picture my-branch main` |
| Understand a plan and ask about its parts | `/illuminate draw the plan in openspec/changes/<name>` |
| See how something works, and ask about it | `/illuminate how does <feature> work?` |
| Get a clean diagram to keep or share | "Use archify. Draw how <feature> works, with a page I can click into." |
| See inside one box | illuminate: select the box and type "Draw what's inside this step". archify: click the box. |
| Ask Claude about a box | illuminate: click it and type. archify: copy the box's link and paste it to Claude with your question. |
| Know whether a plan was really built | "Check every task in openspec/changes/<name> against the code. List what is missing, built differently, or ticked without a test." |

**Which one:** start with plain text. Use illuminate to explore and ask questions. Use archify for a page to keep, and `/branch-picture` for a branch.

**Be careful with**
- illuminate's "done" counts on a plan: ignore them in every language. Use the plan check in the table instead.
- illuminate's "Added" and "Changed" labels and its Before/After view: usable on Swift with the Swift-enabled fork, unreliable on C++, Objective-C++ and Metal.
- illuminate answers questions only while the Claude session that drew the map is open.
- Any diagram: Claude chose what to draw, so something important can be missing. Ask "what did you leave out?"

**Update**
- archify: `npx -y skills@latest update archify --global`
- illuminate: it runs from the fork in `~/work/claude-plugins/illuminate`. Ask Claude: "Merge upstream into my illuminate fork, run its tests, and rebuild it." Then restart Claude Code.
