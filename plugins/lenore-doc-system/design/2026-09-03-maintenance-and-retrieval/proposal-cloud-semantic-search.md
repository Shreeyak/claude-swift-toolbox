---
status: proposed
created: 2026-09-03
artifact:
---

# Semantic search for sessions without Apple Silicon

Give cloud agents and non-Mac machines the same `docs-search.py`
capability the owner's Macs have, so recall, the reverse-drift semantic
tier, and first-step discovery work in every session.

## Today

`scripts/docs-search.py` runs jina-embeddings-v5-text-nano locally on MLX
(Apple Silicon only), keeps a content-hash-keyed index in the gitignored
`.lenore/embeddings/`, and refreshes incrementally on every search. The
index records the model repo and revision; a mismatch triggers a full
rebuild. In a Linux container there is no MLX, no index, and the tool
prints nothing useful. `lenore-docs.py`'s recall step and the landing
check's tier-3 channel silently degrade to grep.

The Apple-Silicon limitation reflects the owner's hardware, not a design
choice; it should not decide what cloud sessions can do.

## Design

**Backend selection** in `docs-search.py`, `LENORE_EMBED_BACKEND` =
`mlx | cpu | jina-api | auto` (default `auto`):

1. `mlx` — the current path, unchanged.
2. `cpu` — the same model on CPU via PyTorch or ONNX, if a non-MLX
   checkpoint of jina-embeddings-v5-text-nano exists on the Hub (to be
   verified; the MLX repo ships only MLX weights and its own `model.py`).
   If it exists, this is the preferred fallback: same model everywhere,
   no key, still offline after the first download. A 210M-parameter model
   embeds a few hundred chunks in well under a minute on a container CPU.
3. `jina-api` — the Jina Embeddings API with `JINA_API_KEY` from the
   environment (cloud environment secrets; never in the repo). Use the
   nearest served model with the same query/document prefixes. The index
   meta already keys on model identity, so a cloud index built with the
   API model and a local index built with the MLX model never mix: each
   machine keeps its own gitignored index, rebuilt on first search.
4. None available — the current fallback message, plus the grep hint.

**Index handling.** Never commit the index (size, churn, model coupling).
A cloud session builds its own on first search; corpus sizes here are
hundreds of chunks, so a cold build is seconds via API and about a
minute on CPU. `--refresh` (no query) is added so the nightly job and
SessionStart can warm it without searching.

**Network.** Cloud environments route HTTPS through a proxy with a
network policy; `api.jina.ai` and `huggingface.co` must be allowed for
the API and CPU paths respectively. The setup docs say which hostnames.

**Consumers that benefit automatically.** `lenore-docs.py` recall,
`code-doc-sync-reviewer`'s tier-3 candidates and coverage-gap check, and
the `recall` subcommand proposed in the playbook proposal.

## Steps

1. Verify whether a torch/ONNX checkpoint of v5-text-nano exists; if
   not, evaluate the closest Jina model the API serves and document the
   quality delta against the local model on one real corpus.
2. Implement backend selection and `--refresh`; keep the MLX path
   byte-identical.
3. Update `references/semantic-search-setup.md`: remove "Apple Silicon
   only" as a framing, add the backend table, the env vars, the hostnames.
4. Add the Jina key to the cloud environment for repos that want it.

## Evaluation on a real corpus

The owner's Lenore test repo (Evascan-Grid) is not reachable from cloud
sessions. Evaluate locally: a small `docs-search-eval.py` that reads a
queries file (query, expected path) and reports recall at 1 and at 3 for
the local backend, then for the API backend on the same corpus. Twenty
queries, half procedural ("how do I start staging"), half conceptual.
Ship the eval script with the plugin so any repo can measure its own
retrieval.

## Done condition

A cloud session in a Lenore repo runs `scripts/docs-search.py "query"`
and gets ranked results within one minute of a cold start, with the
same output format as the Mac, and recall on the eval set within a few
points of the local backend.
