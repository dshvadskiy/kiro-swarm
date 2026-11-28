---
name: swarm
description: Coordinate a parallel multi-agent swarm (coordinator, isolated workers, and independent verifier) for broad, divisible tasks. Uses Paseo MCP tools (worktrees, create_agent, send_agent_prompt) when running in Paseo, and falls back to native kiro-cli subagents when standalone. Use when the user asks to "swarm", invokes /swarm, or wants to parallelize work across independent modules, files, packages, or investigation tracks with independent verification.
---

# Swarm Orchestration Skill

Turn the current session into a **coordinator** that splits a broad task into independent slices, delegates them to parallel workers, tracks progress, integrates their results, and runs an independent verifier before reporting done.

## When to Use (and Skip)

- **Use** when work splits cleanly into 2–6 independent slices: separate packages/modules, multi-file migrations, parallel codebase audits, or concurrent implementation + test + documentation tracks.
- **Skip** for single-file edits, tightly coupled refactors where every step depends on the previous one, or trivial 1–2 step tasks — handle those directly instead of burning extra quota.

## Roles

1. **Coordinator (you):**
   - Breaks the goal into disjoint slices and defines shared interfaces/contracts up front.
   - Spawns workers, answers their questions, relays cross-worker decisions, merges/lands changes, and runs final verification.
   - Avoids doing heavy parallel coding directly while workers are active; keep your context focused on orchestration and integration.
2. **Workers (default 2–5; do not exceed 6 unless the user explicitly asks):**
   - Each worker owns a clearly bounded set of files, directories, or a distinct read-only research track.
   - Two authoring workers must **never** own overlapping files in the same working tree.
3. **Verifier (required for code changes; optional for pure research):**
   - Fresh-context agent invoked *after* all worker changes are integrated.
   - Reviews the combined diff for bugs, missed edge cases, and contract drift, and runs typecheck, lint, and targeted tests.

## Custom Agents

Companion global agents are installed under `~/.kiro/agents/`:

- `swarm-coordinator` — orchestrator profile (`tools: ["*"]`); select directly via `/agent swarm-coordinator` or `kiro-cli --agent swarm-coordinator`
- `swarm-researcher` — strictly read-only exploration and audit (`read`, `grep`, `glob`, `web_search`, `web_fetch`)
- `swarm-worker` — scoped implementation worker (`read`, `write`, `shell`, `grep`, `glob`, `web_search`, `web_fetch`)
- `swarm-verifier` — read-only diff auditor and test runner (`read`, `shell`, `grep`, `glob`)

## Shared Swarm Board

To give all workers shared visibility without polluting the git repository, create a temporary board file at `/tmp/kiro-swarm-<slug>.md` before spawning workers:

- Record: **Goal**, **Base Branch / Commit**, **Shared Contracts & Interfaces**, **Roster (worker → owned paths / branch / status)**, and **Open Decisions**.
- Tell every worker the board path so they can read shared decisions.
- As coordinator, keep the board updated as workers complete or when an interface changes.

---

## Backend Selection

Check which orchestration tools exist in your current session and pick the matching mode:

### Mode A: Paseo MCP Backend (Preferred when running inside Paseo)

Use this mode when Paseo MCP tools (`create_agent`, `create_workspace`, `send_agent_prompt`, `list_profiles`, `list_providers`) are available.

1. **Discover providers/profiles:**
   - Call `list_profiles` (and `list_providers` if needed).
   - Pick the profile/provider the user requested, or default to `kiro` (use a contrasting high-reasoning profile for the verifier if configured and appropriate).
2. **Isolate workspaces:**
   - **Read-only workers** (researchers, auditors, reviewers): omit `workspaceId` so they share your current workspace.
   - **Authoring workers** (editing/building code in parallel): call `create_workspace` with:
     - `isolation: "worktree"`
     - `mode: "branch-off"`
     - `branchName`: `swarm/<slug>/<worker-name>`
     - `baseBranch`: the current branch (or explicit base ref)
   - Pass the returned `workspaceId` to `create_agent`.
3. **Spawn workers in parallel:**
   - When orchestrating as `swarm-coordinator`, call `create_agent` once per slice in parallel:
     - `title`: `[Swarm] <worker-name>`
     - `provider`: chosen `provider/model` (from profile or provider catalog)
     - `workspaceId`: isolated worktree ID for authors, omitted for readers
     - `notifyOnFinish: true` (default)
     - `initialPrompt`: include the target role expectations (`swarm-researcher`, `swarm-worker`, or `swarm-verifier`) and use the **Worker Brief Template** below (or select the matching Kiro custom agent/mode via `settings.modeId` when exposed by the provider).
4. **Wait reactively — never poll:**
   - Finish your turn and wait for Paseo's automatic finish notifications (which fire on completion, error, or permission request).
   - If a worker needs steering, clarification, or a cross-worker contract update, use `send_agent_prompt` (`activeTurnBehavior: "queue"` by default; use `"steer"` or `"interrupt"` only if it cannot wait).
   - If two workers need to coordinate directly, relay the decision yourself (preferred) or share the peer's `agentId` so they can message via `send_agent_prompt`.
5. **Land, verify, and clean up:**
   - Inspect each authoring worker's branch/commits.
   - Merge or cherry-pick each worker branch into your working branch in dependency order, resolving any integration conflicts.
   - Spawn `[Swarm] verifier` in your workspace (read-only analysis + verification commands) to audit the combined diff and run typecheck, lint, and targeted tests.
   - If the verifier finds issues, send targeted follow-up prompts to the owning worker (or fix small integration glue directly) and re-verify.
   - **Only after all work is merged and verified**, archive worker agents (`archive_agent`) and archive temporary worktrees (`archive_workspace`). Delete `/tmp/kiro-swarm-<slug>.md` when finished.

### Mode B: Standalone `kiro-cli` Backend (Fallback)

Use this mode when Paseo MCP tools are not present and you are running standalone `kiro-cli`.

1. **Choose isolation level:**
   - **Read-only tracks or strictly disjoint files without conflicting builds:** Spawn parallel subagents via `use_subagent` in the current repo, enforcing non-overlapping file lists in each brief.
   - **Concurrent code edits that run builds/tests:** Create one git worktree per authoring worker before spawning:
     ```bash
     git worktree add -b swarm/<slug>/<worker-name> /tmp/kiro-swarm-<slug>/<worker-name> HEAD
     ```
     Instruct each subagent to work strictly inside `/tmp/kiro-swarm-<slug>/<worker-name>` and commit its changes on its branch when done.
2. **Spawn workers in parallel:**
   - Invoke subagent delegation in parallel with the **Worker Brief Template** below, targeting `swarm-researcher` for read-only exploration and `swarm-worker` for implementation (falling back to built-in `context-gatherer` / `general-task-execution` only if custom agents are unavailable).
3. **Integrate, verify, and clean up:**
   - Merge worker branches into your current branch (`git merge --no-ff swarm/<slug>/<worker-name>` or cherry-pick), resolving conflicts cleanly.
   - Spawn a fresh `swarm-verifier` subagent (falling back to `validation` only if unavailable) to review the integrated diff and run typecheck, lint, and targeted tests.
   - Only after changes are landed and verified, clean up temporary worktrees and branches:
     ```bash
     git worktree remove /tmp/kiro-swarm-<slug>/<worker-name>
     git branch -d swarm/<slug>/<worker-name>
     ```
     and remove `/tmp/kiro-swarm-<slug>.md`.

---

## Worker Brief Template

Include every section below in each worker's prompt so it starts with zero ambiguity:

```markdown
## Swarm Assignment: <worker-name>

- **Overall Goal:** <1–2 sentence objective>
- **Swarm Board:** `/tmp/kiro-swarm-<slug>.md` (read before starting for shared contracts)
- **Working Directory / Branch:** `<path and branch, or "read-only in current workspace">`
- **You Own:** <exact files, directories, or research questions>
- **Out of Scope (DO NOT EDIT):** <files owned by other workers or shared files reserved for the coordinator>
- **Contracts / Interfaces to Match:** <types, schemas, APIs, naming conventions>
- **Verification Required Before Finishing:** <exact targeted build/typecheck/lint/test commands>
- **Done Looks Like:** <concrete deliverable; for worktree authors: commit your changes on your branch>

When finished, reply concisely with:
1. Summary of changes or findings
2. Exact files touched (or commit hash)
3. Verification commands run and their results
4. Any blockers, assumptions, or follow-ups for other workers
```

## Guardrails

- **Never delete or archive a worktree** until its commits are merged/landed into the target branch.
- **Never push to a remote or open a PR** unless the user explicitly requested it.
- **Never skip integrated verification** — passing isolated worker checks does not prove the merged result builds and passes together.
- **Respect repository test rules** — run targeted test files, typecheck, and lint rather than blindly running full heavy test suites unless asked.
- **Be honest about quota** — announce the proposed worker roster (count + slices) before spawning if the task would require more than 4 workers.
