# kiro-swarm

A `/swarm` skill and companion custom agents for **Kiro CLI** (`kiro-cli` 3.5+), supporting both **Paseo** (`paseo.sh` MCP orchestration) and **standalone `kiro-cli`** (subagents + `git worktree`).

## What's included

- [`skills/swarm/SKILL.md`](skills/swarm/SKILL.md) — `/swarm` coordinator workflow, shared board (`/tmp/kiro-swarm-<slug>.md`), worker brief template, and Paseo/standalone backends.
- Custom agents (`agents/*.json`):

| Agent | Role | Tool Scope |
| --- | --- | --- |
| `swarm-coordinator` | Splits tasks into disjoint slices, maintains the shared board, manages worktrees, integrates branches, and triggers verification | `*` |
| `swarm-researcher` | Read-only codebase exploration, dependency tracing, and web/doc lookup | `read`, `grep`, `glob`, `web_search`, `web_fetch` |
| `swarm-worker` | Scoped implementation worker for an assigned slice/worktree | `read`, `write`, `shell`, `grep`, `glob`, `web_search`, `web_fetch` |
| `swarm-verifier` | Independent read-only diff auditor and test/lint/typecheck runner (`VERDICT: PASS` / `FAIL`) | `read`, `shell`, `grep`, `glob` |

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
- `--link` — symlink instead of copying (local checkout only)
- `--no-validate` — skip `kiro-cli agent validate`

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
kiro-cli agent list | grep swarm-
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
