#!/usr/bin/env bash
# usage: scripts/doc-status.sh
# what it does: prints one status line summarizing doc-system drift
# (last journal age, commit gap, stale branch-task files, bug count,
# Someday count, stale/dangling desk links, semantic-index staleness,
# unreflected experiment runs, untriaged run outputs, orphan store dirs,
# open/unpointed proposals, openspec changes fully/nearly done but not
# archived, spine size pressure, published HTML missing its recorded URL).
# Docs root: a committed `docs-root: <path>` line in CLAUDE.md (present in
# every worktree/clone once set up) > LENORE_DOCS_ROOT env > default `docs`.
# Silent (exit 0) when this repo has no Lenore install at that root. Fast —
# meant to run on every session start.
set -uo pipefail

git rev-parse --is-inside-work-tree >/dev/null 2>&1 || exit 0
root=$(git rev-parse --show-toplevel 2>/dev/null) || exit 0
cd "$root" || exit 0

DOCS_ROOT=$(sed -n 's/^docs-root: *//p' CLAUDE.md 2>/dev/null | tail -1)
DOCS_ROOT="${DOCS_ROOT:-${LENORE_DOCS_ROOT:-docs}}"
if [ ! -f "$DOCS_ROOT/CLAUDE.md" ]; then
  grep -q '^docs-system:' CLAUDE.md 2>/dev/null && echo "lenore: docs root '$DOCS_ROOT' has no CLAUDE.md — re-run /setup"
  exit 0
fi

now=$(date +%s)
day=86400

# --- last journal entry age + commits since ---------------------------
journal_part=""
if [ -d "$DOCS_ROOT/journal" ] && [ -n "$(ls -A "$DOCS_ROOT/journal" 2>/dev/null)" ]; then
  newest_sha=$(git log -1 --diff-filter=A --format=%H -- "$DOCS_ROOT/journal/*" 2>/dev/null)
  if [ -n "${newest_sha:-}" ]; then
    newest_commit=$(git log -1 --format=%ct "$newest_sha" 2>/dev/null)
    age_days=$(( (now - newest_commit) / day ))
    commits_since=$(git rev-list --count --first-parent "${newest_sha}..HEAD" 2>/dev/null | tr -d ' ')
    journal_part="last journal ${age_days}d ago (${commits_since} commits)"
  fi
fi
[ -z "$journal_part" ] && journal_part="no journal entries yet"

# --- stale branch-task files (no commits on branch in 14 days, or the
# branch no longer exists at all — slug convention: branch name with every
# "/" replaced by "-") ---------------------------------------------------
stale_branch_tasks=0
stale_task_files=""
if [ -d "$DOCS_ROOT/tasks" ]; then
  # Build slug -> branch-name map for all local branches once.
  branch_slugs=$(git for-each-ref --format='%(refname:short)' refs/heads 2>/dev/null)
  for f in "$DOCS_ROOT"/tasks/branch-*.md; do
    [ -e "$f" ] || continue
    slug=$(basename "$f" .md | sed 's/^branch-//')
    match=""
    while IFS= read -r b; do
      [ -z "$b" ] && continue
      b_slug=$(printf '%s' "$b" | tr '/' '-')
      if [ "$b_slug" = "$slug" ]; then
        match="$b"
        break
      fi
    done <<< "$branch_slugs"
    if [ -n "$match" ]; then
      last_commit=$(git log -1 --format=%ct "$match" 2>/dev/null || echo 0)
      age_days=$(( (now - last_commit) / day ))
      [ "$age_days" -ge 14 ] && stale_branch_tasks=$((stale_branch_tasks + 1))
    else
      # branch no longer exists locally — the strongest staleness signal
      stale_branch_tasks=$((stale_branch_tasks + 1))
      stale_task_files="${stale_task_files}stale-task:${f} "
    fi
  done
fi

# --- bug count ----------------------------------------------------------
bug_count=0
if [ -d "$DOCS_ROOT/bugs" ]; then
  bug_count=$(ls "$DOCS_ROOT"/bugs/*.md 2>/dev/null | wc -l | tr -d ' ')
fi

# --- Someday count --------------------------------------------------------
someday_count=0
if [ -f "$DOCS_ROOT/tasks/project.md" ]; then
  someday_count=$(awk '/^#+ *Someday/{f=1;next} /^#+ /{f=0} f && /^[-*] /{c++} END{print c+0}' "$DOCS_ROOT/tasks/project.md")
fi

# --- stale / dangling desk links -----------------------------------------
stale_desk=0
dangling_desk=0
if [ -d "$DOCS_ROOT/desk" ]; then
  for l in "$DOCS_ROOT"/desk/*; do
    [ -L "$l" ] || continue
    if [ ! -e "$l" ]; then
      dangling_desk=$((dangling_desk + 1))
      continue
    fi
    mtime=$(stat -f %m "$l" 2>/dev/null || stat -c %Y -- "$l" 2>/dev/null || echo "$now")
    age_days=$(( (now - mtime) / day ))
    [ "$age_days" -ge 14 ] && stale_desk=$((stale_desk + 1))
  done
fi

desk_part="desk: ${stale_desk} stale, ${dangling_desk} dangling"

# --- semantic-search index staleness (docs-search.py) --------------------
docs_index_part=""
common_dir=$(git -C "$root" rev-parse --git-common-dir 2>/dev/null) || common_dir=".git"
case "$common_dir" in /*) ;; *) common_dir="$root/$common_dir" ;; esac
emb_meta="$common_dir/lenore/embeddings/meta.json"
[ -f "$emb_meta" ] || emb_meta=".lenore/embeddings/meta.json"   # pre-shared-cache layout
[ -f "$emb_meta" ] || emb_meta=".docs-embeddings/meta.json"     # pre-.lenore layout
if [ -f "$emb_meta" ]; then
  stale_docs=$(find "$DOCS_ROOT" -type f \( -name "*.md" -o -name "*.html" \) -newer "$emb_meta" 2>/dev/null | grep -v "^$DOCS_ROOT/desk/" | wc -l | tr -d ' ')
  stale_exp=0
  [ -d experiments ] && stale_exp=$(find experiments -maxdepth 3 -type f \( -name "README.md" -o -path "*/notebook/*.md" -o -path "*/runs/*.md" \) -newer "$emb_meta" 2>/dev/null | wc -l | tr -d ' ')
  stale_spec=0
  [ -d openspec ] && stale_spec=$(find openspec -type f -name "*.md" ! -name "tasks.md" -newer "$emb_meta" 2>/dev/null | wc -l | tr -d ' ')
  stale_total=$((stale_docs + stale_exp + stale_spec))
  # docs-search.py auto-refreshes incrementally on every search, so this
  # isn't "stale" in the sense of giving wrong answers — just files that
  # haven't been embedded yet; the next search embeds them automatically.
  [ "$stale_total" -gt 0 ] && docs_index_part=" · docs-index: ${stale_total} pending (embeds on next search)"
else
  # Bounded scan: stop counting past 21 — we only need to know ">20", not
  # the exact count, so don't walk the whole tree on a huge repo.
  doc_file_count=$(find "$DOCS_ROOT" -type f \( -name "*.md" -o -name "*.html" \) 2>/dev/null | grep -v "^$DOCS_ROOT/desk/" | head -21 | wc -l | tr -d ' ')
  if [ "$doc_file_count" -gt 20 ]; then
    total_doc_files=21
  else
    exp_file_count=0
    [ -d experiments ] && exp_file_count=$(find experiments -maxdepth 2 -type f -name "README.md" 2>/dev/null | wc -l | tr -d ' ')
    total_doc_files=$((doc_file_count + exp_file_count))
  fi
  if [ "$total_doc_files" -gt 20 ]; then
    docs_index_part=" · docs-index: none (semantic search off — see semantic-search-setup)"
  fi
fi

# --- dangling pointers (task "— details:" -> notes/proposals, note "Revises") --
dangling_ptr_part=""
dang=""
if [ -d "$DOCS_ROOT/tasks" ]; then
  for tf in "$DOCS_ROOT"/tasks/*.md; do
    [ -e "$tf" ] || continue
    for ref in $(grep -oE "($DOCS_ROOT/)?(notes|proposals)/[A-Za-z0-9._-]+(/index)?\\.md" "$tf" 2>/dev/null | sort -u); do
      rel="${ref#"$DOCS_ROOT"/}"
      [ -f "$DOCS_ROOT/$rel" ] || dang="${dang}${tf}->${rel} "
    done
  done
fi
if [ -d "$DOCS_ROOT/notes" ]; then
  for ref in $(grep -hoE "^Revises ($DOCS_ROOT/)?notes/[A-Za-z0-9._-]+\\.md" "$DOCS_ROOT"/notes/*.md 2>/dev/null | awk '{print $2}' | sort -u); do
    rel="${ref#"$DOCS_ROOT"/}"
    [ -f "$DOCS_ROOT/$rel" ] || dang="${dang}revises->${rel} "
  done
fi
if [ -n "$dang" ]; then
  dang_n=$(printf '%s' "$dang" | wc -w | tr -d ' ')
  dang_first=$(printf '%s' "$dang" | awk '{print $1}')
  dangling_ptr_part=" · dangling-pointers: ${dang_n} (${dang_first})"
fi

# --- unreflected experiment runs (>=2 runs committed after README's last commit) --
unreflected_part=""
unref=""
if [ -d experiments ]; then
  for er in experiments/*/README.md; do
    [ -e "$er" ] || continue
    exp=${er%/README.md}
    readme_ct=$(git log -1 --format=%ct -- "$er" 2>/dev/null)
    [ -n "$readme_ct" ] || continue
    newer=0
    for rf in "$exp"/notebook/*.md "$exp"/runs/*.md; do
      [ -e "$rf" ] || continue
      run_ct=$(git log -1 --format=%ct -- "$rf" 2>/dev/null)
      [ -n "$run_ct" ] || continue
      [ "$run_ct" -gt "$readme_ct" ] && newer=$((newer + 1))
    done
    [ "$newer" -ge 2 ] && unref="${unref}$(basename "$exp") "
  done
fi
if [ -n "$unref" ]; then
  unref_n=$(printf '%s' "$unref" | wc -w | tr -d ' ')
  unref_first=$(printf '%s' "$unref" | awk '{print $1}')
  unreflected_part=" · unreflected-runs: ${unref_n} exp (${unref_first})"
fi

# --- experiment store health (untriaged run outputs + orphaned store dirs) --
# Untriaged: out/<run>/ dirs newer than the experiment's .lenore-triaged
# marker (touched by /doc-cleanup's triage pass); all of them if no marker.
# Orphan: a data/experiments/<name> with no experiments/<name> in the repo.
store_part=""
if [ -d data/experiments ]; then
  untriaged=0
  orphans=0
  orphan_first=""
  for sd in data/experiments/*/; do
    [ -d "$sd" ] || continue
    name=$(basename "$sd")
    if [ ! -d "experiments/$name" ]; then
      orphans=$((orphans + 1))
      [ -z "$orphan_first" ] && orphan_first="$name"
      continue
    fi
    if [ -d "$sd/out" ]; then
      # ! -name '.*' skips the CLI's hidden .runNNN.lock reservation dirs
      if [ -f "$sd/.lenore-triaged" ]; then
        n=$(find "$sd/out" -mindepth 1 -maxdepth 1 -type d ! -name '.*' -newer "$sd/.lenore-triaged" 2>/dev/null | wc -l | tr -d ' ')
      else
        n=$(find "$sd/out" -mindepth 1 -maxdepth 1 -type d ! -name '.*' 2>/dev/null | wc -l | tr -d ' ')
      fi
      untriaged=$((untriaged + n))
    fi
  done
  [ "$untriaged" -gt 0 ] && store_part="${store_part} · untriaged-runs: ${untriaged}"
  [ "$orphans" -gt 0 ] && store_part="${store_part} · orphan-store-dirs: ${orphans} (${orphan_first})"
fi

# --- proposals (open count + orphans: proposed/deferred with no task pointer) --
proposals_part=""
if [ -d "$DOCS_ROOT/proposals" ]; then
  open_props=0
  orphan_props=0
  orphan_first=""
  for pf in "$DOCS_ROOT"/proposals/*.md; do
    [ -e "$pf" ] || continue
    st=$(sed -n '/^---$/,/^---$/p' "$pf" | sed -n 's/^status:[[:space:]]*//p' | head -1 | tr '[:upper:]' '[:lower:]')
    case "$st" in
      proposed|deferred)
        open_props=$((open_props + 1))
        pbase=$(basename "$pf")
        if ! grep -qF "$pbase" "$DOCS_ROOT"/tasks/*.md 2>/dev/null; then
          orphan_props=$((orphan_props + 1))
          [ -z "$orphan_first" ] && orphan_first="$pbase"
        fi
        ;;
    esac
  done
  [ "$open_props" -gt 0 ] && proposals_part=" · proposals-open: ${open_props}"
  [ "$orphan_props" -gt 0 ] && proposals_part="${proposals_part} · proposals-unpointed: ${orphan_props} (${orphan_first} — add a task pointer or flip its status)"
fi

# --- openspec change folders that look done but aren't archived -------------
# Fully-checked tasks.md -> land auto-archives, so a lingering one means a
# landing was skipped; mostly-checked (>=90%) -> nag to land or defer.
spec_nag_part=""
if [ -d openspec/changes ]; then
  spec_done=""
  for tf in openspec/changes/*/tasks.md; do
    [ -e "$tf" ] || continue
    case "$tf" in openspec/changes/archive/*) continue ;; esac
    total=$(grep -cE '^\s*- \[[ xX]\]' "$tf" 2>/dev/null || echo 0)
    [ "$total" -gt 0 ] || continue
    done_n=$(grep -cE '^\s*- \[[xX]\]' "$tf" 2>/dev/null || echo 0)
    if [ $(( done_n * 100 )) -ge $(( total * 90 )) ]; then
      spec_done="${spec_done}$(basename "$(dirname "$tf")")(${done_n}/${total}) "
    fi
  done
  if [ -n "$spec_done" ]; then
    spec_nag_part=" · spec-changes-complete: $(printf '%s' "$spec_done" | sed 's/ *$//') — archive at landing (all boxes checked auto-archives; a few pending needs a defer decision)"
  fi
fi

# --- spine size pressure (system chapters cap ~8, premises cap ~15) ---------
spine_part=""
if [ -d "$DOCS_ROOT/system" ]; then
  chapters=$(ls "$DOCS_ROOT"/system/*.md 2>/dev/null | wc -l | tr -d ' ')
  [ "$chapters" -gt 8 ] && spine_part=" · system-chapters: ${chapters} (soft cap 8 — merge before splitting further)"
fi
if [ -f "$DOCS_ROOT/system/premises.md" ]; then
  premises=$(grep -cE '^\*\*[a-z0-9]' "$DOCS_ROOT/system/premises.md" 2>/dev/null || true)
  [ "${premises:-0}" -gt 15 ] && spine_part="${spine_part} · premises: ${premises} (soft cap 15 — a premise list that grows into an essay stops being read)"
fi

# --- published HTML without a recorded URL ----------------------------------
# A committed .html report whose file records no published/artifact URL is
# findable only in a conversation log — the exact loss this check prevents.
html_part=""
nohtmlurl=0
for hf in $(find "$DOCS_ROOT" experiments -maxdepth 4 -type f -name '*.html' 2>/dev/null | grep -v "^$DOCS_ROOT/desk/"); do
  grep -qiE 'published:|claude\.ai/(code/)?artifact' "$hf" 2>/dev/null || nohtmlurl=$((nohtmlurl + 1))
done
[ "$nohtmlurl" -gt 0 ] && html_part=" · html-no-url: ${nohtmlurl} (add 'published: <url>' in the file's top comment, or note it was never published)"

stale_task_part=""
if [ -n "$stale_task_files" ]; then
  stale_task_part=" · $(printf '%s' "$stale_task_files" | sed 's/ *$//')"
fi

# --- doc-health due (drift since the last health-check journal entry) -------
# The marker is the newest <docs-root>/journal/*doc-health*.md entry (the
# /doc-health run writes one). Due only when BOTH thresholds pass: >=14 days
# AND >=30 commits since the marker date — an untouched repo never nags.
# Never-checked repos nag once the repo has real history (>=30 commits total).
health_part=""
if [ -d "$DOCS_ROOT/journal" ]; then
  health_marker=$(ls "$DOCS_ROOT"/journal/*doc-health*.md 2>/dev/null | sort | tail -1)
  if [ -n "$health_marker" ]; then
    hdate=$(basename "$health_marker" | grep -oE '^[0-9]{4}-[0-9]{2}-[0-9]{2}' || true)
    if [ -n "$hdate" ]; then
      now_epoch=$(date +%s)
      h_epoch=$(date -j -f '%Y-%m-%d' "$hdate" +%s 2>/dev/null || date -d "$hdate" +%s 2>/dev/null || echo "$now_epoch")
      h_days=$(( (now_epoch - h_epoch) / 86400 ))
      h_commits=$(git rev-list --count HEAD --since="$hdate" 2>/dev/null || echo 0)
      if [ "$h_days" -ge 14 ] && [ "${h_commits:-0}" -ge 30 ]; then
        health_part=" · doc-health: due (last check ${h_days}d/${h_commits} commits ago — run /doc-health)"
      fi
    fi
  else
    # Never checked: nag only once the repo has real history AND age —
    # a fresh repo sprinting 30 commits in two days shouldn't open red.
    total_commits=$(git rev-list --count HEAD 2>/dev/null || echo 0)
    if [ "${total_commits:-0}" -ge 30 ]; then
      first_epoch=$(git log --reverse --format=%ct 2>/dev/null | head -1)
      now_epoch=$(date +%s)
      repo_days=$(( (now_epoch - ${first_epoch:-$now_epoch}) / 86400 ))
      [ "$repo_days" -ge 14 ] && health_part=" · doc-health: never (run /doc-health)"
    fi
  fi
fi

echo "${DOCS_ROOT}: ${journal_part} · stale branch-tasks: ${stale_branch_tasks} · bugs: ${bug_count} · someday: ${someday_count} · ${desk_part}${docs_index_part}${dangling_ptr_part}${unreflected_part}${store_part}${proposals_part}${spec_nag_part}${spine_part}${html_part}${health_part}${stale_task_part}"
