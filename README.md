# kiro-swarm

A `/swarm` skill and companion custom agents for **Kiro CLI** (`kiro-cli` 3.5+), supporting both **Paseo** (`paseo.sh` MCP orchestration) and **standalone `kiro-cli`** (subagents + `git worktree`).

## What's included

- [`skills/swarm/SKILL.md`](skills/swarm/SKILL.md) — `/swarm` coordinator workflow with pre-flight charter extraction, read-only audit mode, build/migration mode, shared board (`/tmp/kiro-swarm-<slug>.md`), worker brief template, and bounded adversarial verification.
- [`templates/swarm-charter.md`](templates/swarm-charter.md) — optional drop-in charter template for `.kiro/steering/swarm-charter.md` (or `AGENTS.md`).
- [`CHEATSHEET.md`](CHEATSHEET.md) — quick reference combining `kiro-swarm` with `mattpocock/skills` (`/wayfinder`, `/grill-me`, `/to-spec`, `/to-tickets`, `/tdd`).
- Custom agents (`agents/*.json`):

| Agent | Role | Tool Scope |
| --- | --- | --- |
| `swarm-coordinator` | Pre-flight charter extraction, slicing, shared board, worktree orchestration, integration, and bounded verification | `*` |
| `swarm-researcher` | Read-only codebase exploration, audit tracks, dependency tracing, and web/doc lookup | `read`, `grep`, `glob`, `web_search`, `web_fetch` |
| `swarm-worker` | Scoped implementation worker for an assigned slice/worktree | `read`, `write`, `shell`, `grep`, `glob`, `web_search`, `web_fetch` |
| `swarm-verifier` | Independent adversarial diff auditor (requirement-by-requirement check + re-runs tests/lint/typecheck, `VERDICT: PASS` / `FAIL`) | `read`, `shell`, `grep`, `glob` |

## Quick install (global)

Install into `~/.kiro/` on any machine with `curl` and `bash`:

```bash
curl -fsSL https://raw.githubusercontent.com/dshvadskiy/kiro-swarm/main/install.sh | bash
```

## Project-local install

Install into `./.kiro/` of the current repository:

```bash
curl -fsSL https://raw.githubusercontent.com/dshvadskiy/kiro-swarm/main/install.sh | bash -s -- --project
```

Or specify a target project directory:

```bash
./install.sh --project /path/to/your/repo
```

## Role-based model tiering (optional)

Agents leave `model` unset by default so they inherit your active Kiro model. To save quota by assigning a stronger reasoning model to planning/verification and a faster coding model to parallel workers/researchers:

```bash
curl -fsSL https://raw.githubusercontent.com/dshvadskiy/kiro-swarm/main/install.sh | bash -s -- \
  --coordinator-model <strong-reasoning-model> \
  --worker-model <fast-coding-model> \
  --verifier-model <strong-reasoning-model>
```

(`--worker-model` applies to both `swarm-worker` and `swarm-researcher` unless `--researcher-model` is also specified.)

## Clone & symlink install

If you want to customize the skill/agents locally and keep your repo in sync:

```bash
git clone https://github.com/dshvadskiy/kiro-swarm.git
cd kiro-swarm
./install.sh --link
```

Installer flags:
- `--global` — install to `${KIRO_HOME:-$HOME/.kiro}` (default)
- `--project [DIR]` — install to `<DIR>/.kiro`
- `--link` — symlink instead of copying (local checkout only; incompatible with `--*-model`)
- `--no-validate` — skip `kiro-cli agent validate`
- `--coordinator-model MODEL` — set `model` on `swarm-coordinator.json`
- `--worker-model MODEL` — set `model` on `swarm-worker.json` (and `swarm-researcher.json` unless overridden)
- `--researcher-model MODEL` — set `model` on `swarm-researcher.json`
- `--verifier-model MODEL` — set `model` on `swarm-verifier.json`

## Adversarial verification & bounded retries

- `swarm-verifier` has no write tools, **never trusts worker-claimed test results**, independently re-runs typecheck, lint, and targeted tests, and scores every requirement item-by-item (`PASS` / `FAIL`) before issuing `VERDICT: PASS` or `VERDICT: FAIL`.
- Fix-and-reverify loops are capped at **2 rounds** before escalating to you with exact diagnostics.

## Prompt cookbook

1. **Pre-flight repo map**
   ```text
   /swarm audit Map this repository's packages, entry points, build/test commands, and key conventions without editing any files.
   ```
2. **Read-only multi-track audit**
   ```text
   /swarm audit Run 4 parallel read-only tracks across <path>: (1) architecture & data flow, (2) bugs & race conditions, (3) security & auth boundaries, (4) test coverage gaps. Cite file:line for every finding.
   ```
3. **Parallel feature build**
   ```text
   /swarm build Implement <feature> across <module-a>, <module-b>, and tests. Define shared types on the swarm board first, isolate authors in worktrees, and run swarm-verifier before merging.
   ```
4. **Multi-package migration / refactor**
   ```text
   /swarm migrate Migrate <pattern-old> to <pattern-new> across <pkg-1>, <pkg-2>, and <pkg-3>. Keep shared exports untouched by workers until integration, then run targeted typecheck/lint/tests via swarm-verifier.
   ```

## Usage

### Standalone `kiro-cli`
- Invoke from any session: `/swarm <your task>`
- Or launch directly as the coordinator:
  ```bash
  kiro-cli --agent swarm-coordinator
  ```
- Switch mid-session: `/agent swarm-coordinator`

### Inside Paseo (`paseo.sh`)
Run Kiro via Paseo's ACP integration and invoke `/swarm <your task>`. When Paseo MCP tools (`create_workspace`, `create_agent`, `send_agent_prompt`) are present, the coordinator automatically spins up isolated `git` worktrees, spawns parallel Kiro workers with `notifyOnFinish: true`, merges their branches, and runs an independent verifier before cleaning up.

## Verify installation

```bash
kiro-cli agent list 2>&1 | grep swarm-
kiro-cli agent validate --path ~/.kiro/agents/swarm-coordinator.json
```

## Uninstall

Global:

```bash
curl -fsSL https://raw.githubusercontent.com/dshvadskiy/kiro-swarm/main/uninstall.sh | bash
```

Or from a local checkout:

```bash
./uninstall.sh            # global (~/.kiro)
./uninstall.sh --project  # current repo (./.kiro)
```
