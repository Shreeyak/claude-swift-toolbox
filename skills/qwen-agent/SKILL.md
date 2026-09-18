---
name: qwen-agent
description: Day-to-day workflow for the local Qwen3.8-27B coding-agent stack on renderbox — starting/stopping the model servers (llama.cpp router as a user service, vLLM for parallel agents), driving pi/dsh sessions through herdr, switching presets, and the gotchas. Use whenever a task involves running a local model or a pi/dsh session on renderbox.
---

# Local coding agents on renderbox

Setup and rebuild steps live in `machine-infra-setup/machines/renderbox-apps.md` (Local coding
agents). This file is the operating manual: what is running, how to start and stop it, how a
session is driven.

## What runs where

| Piece | Where | Port | Start / stop |
|---|---|---|---|
| Router: `llama-server` (router mode) via `qwen-serve`, presets in `~/models/presets.ini` | renderbox, GPUs 1+2, user unit `qwen-serve` (not enabled) | 8081 | `systemctl --user start|stop qwen-serve` |
| vLLM (HyperQwen, AWQ 4-bit, tensor-parallel) for many agents at once | renderbox, GPUs 1+2, Docker in `~/software/HyperQwen` | 18020 | `docker compose --profile batch|single up -d` / `down` |
| ComfyUI | renderbox, GPUs 1+2, user unit `comfyui` (not enabled) | 8188 | `systemctl --user start|stop comfyui` |
| pi, dsh | both machines; Mac reaches the router at `http://renderbox.tailef0c60.ts.net:8081` | – | per session |

All three GPU workloads use GPUs 1 and 2 and run **one at a time**. The two units refuse to
start while either card is held by something else: `systemctl --user start` returns at once
(it does not wait), the unit lands in `failed` without retrying, and
`systemctl --user status <unit>` shows `GPU 1 is busy: … used by <process>`. Stop that
process and start again. vLLM's `docker compose up` has no such check — run `gpu-free-check 1 2`
by hand first. A running `qwen-serve` holds ~21 GB on each card even when idle, because the Q4
preset has `load-on-startup = true`; stop the unit to free the cards. GPU 0 drives the display
and runs hot; leave it alone.

Auth: API key in `~/.config/llama/api-key` on both machines, exported as `LLAMA_API_KEY` with
`LLAMA_BASE_URL` from `.zshenv`. vLLM uses the same key; model id there is `qwen3.8-27b`.

## Router presets (`~/models/presets.ini`)

- `qwen3.8-27b-q4` — default, loads when the unit starts. 262k context, f16 KV, vision, MTP.
  ~80 tok/s decode, ~1550 tok/s prefill at 24k tokens.
- `qwen3.8-27b-q6` — quality option, 8-bit KV, ~60 tok/s.

One model resident at a time (`--models-max 1`). Switch from pi with `/llama`, or:
`curl -X POST $LLAMA_BASE_URL/models/unload -d '{"model":"qwen3.8-27b-q4"}'` then
`/models/load` (a load right after an unload can 500 until the old instance exits — retry).
Only the loaded preset is visible to pi.

Reasoning effort: presets pin `low`. dsh can pick `off`…`xhigh` per request; pi's llama.cpp
provider sends none, so pi always gets `low`. `xhigh` ≈ 2–3 min per answer.

## Driving a session with herdr

renderbox has a headless herdr session `qwen`. Its server has no unit; after a reboot start it
with `setsid nohup herdr --session qwen server > ~/.config/herdr/sessions/qwen/server.log 2>&1 < /dev/null &`
(the workspace layout comes back, the processes in it do not). Attach from the Mac with
`herdr --remote renderbox --session qwen`.

Pattern for a task, run over `ssh renderbox`:

```bash
pane=$(herdr --session qwen workspace create --cwd ~/work/<project> --label <name> | jq -r .result.root_pane.pane_id)
herdr --session qwen agent start <name> --kind pi --pane "$pane"
herdr --session qwen agent prompt <name> "<task>"
herdr --session qwen agent list                       # idle / working / blocked
herdr --session qwen pane read "$pane" | tail -40      # what pi printed
herdr --session qwen agent send-keys <name> ctrl+c     # interrupt; esc, enter as needed
```

dsh is not a herdr agent kind: `herdr --session qwen pane run "$pane" "dsh --profile headless '<task>'"`
(or its web UI on 3080). To watch the router's log in a pane: `pane run <pane> "journalctl --user -fu qwen-serve"`.

pi's model catalog (`~/.pi/agent/models-store.json`) is written only by an interactive `/model`
refresh (`agent prompt <name> "/model"`, `send-keys ctrl+s`, `enter`); `pi -p` print mode reads
only that file. Redo it after adding a preset.

## Gotchas

- `.zshrc` exports every `.env` on `cd`. HyperQwen's `.env` sets `CUDA_VISIBLE_DEVICES=1,2`; a
  `qwen-serve` started from a shell that visited that directory maps `CUDA1` to the wrong card
  and dies with a bogus OOM. Use the unit, which has a clean environment.
- A wedged GPU (Xid 79) makes `sudo reboot` hang at the last step: pings answer, ssh refuses.
  Power-cycle.
- Retired by measurement, don't retry: Q8_0 weights (28 tok/s), `--split-mode tensor`
  (+14 % decode, −25–40 % prefill; no P2P on these cards), `ubatch` > 512.
- PCIe P2P is blocked: the patched driver needs Resizable BAR, and the cards' vBIOS caps BAR1
  at 256 MB; the box also boots legacy BIOS. Not worth the vBIOS flashes.

## Probes (`~/work/sandbox/qwen-agent-eval`)

`bench2.py <preset> [--needle --vision --efforts]` (long-context/vision/effort),
`bench_conc.py <base_url> <model> --levels 1,8,32` (concurrency), `codecheck.py <base_url> <model>`
(5 coding tasks with hidden tests), `bench.py <preset>` (original MTP comparison).
