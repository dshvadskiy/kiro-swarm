# `kiro-swarm` + `mattpocock/skills` Cheatsheet

```text
[0. FOG OF WAR]         [1. LOCK DESIGN]         [2. PARALLEL BUILD]         [3. VERIFY GATE]
/wayfinder         ──▶  /grill-me           ──▶  /swarm build           ──▶  swarm-verifier
(decisions only)        /to-spec                 (worktrees + /tdd)          (re-run tests,
 ├─ /swarm audit        /to-tickets (DAG)        swarm-worker × N             spec + standards,
 └─ /prototype                                                                max 2 retries)
```

---

## 1. Where to Start (Decision Router)

| What you're facing | Start with | Skip |
| --- | --- | --- |
| **Multi-session rewrite / migration / greenfield** | `/wayfinder` (use `/swarm audit` on research tickets) | Don't code until map has 0 open decisions |
| **Medium feature, fuzzy edge cases** | `/grill-me` → `/to-spec` → `/to-tickets` → `/swarm build` | `/wayfinder` |
| **Clear spec, spans 2–6 modules/packages** | `/swarm build` (workers follow `/tdd`) | `/wayfinder`, `/grill-me` |
| **Mechanical refactor across packages** | `/swarm migrate` | Phase 0 & 1 |
| **Unknown repo / security / bug hunt** | `/swarm audit` (read-only) | Worktrees & verifier |
| **Single tricky bug or 1–2 file change** | `/diagnose` → `/tdd` | `/wayfinder` & `/swarm` |

---

## 2. Stage-by-Stage Pipeline

| Stage | Skills / Agents | What happens | Done when |
| --- | --- | --- | --- |
| **0. Map unknowns** | `/wayfinder`, `/swarm audit`, `/prototype`, `/grill-with-docs` | Clear "fog of war" across sessions. Every ticket = **one decision**, not code. | Zero open decision tickets on the map |
| **1. Spec & DAG** | `/grill-me` → `/to-spec` → `/to-tickets` | Resolve edge cases 1-on-1, freeze contracts, slice into vertical tickets with blocking edges. | Spec + ordered wave DAG agreed |
| **2. Pre-flight** | `swarm-coordinator` | Read `AGENTS.md` / `.kiro/steering/*`, extract exact build/lint/test & forbidden commands into `/tmp/kiro-swarm-<slug>.md`. | Board written, disjoint file ownership set |
| **3. Wave build** | `swarm-worker` × 2–5 + `/tdd` | Spawn unblocked DAG wave in isolated git worktrees (or Paseo workspaces). Each worker does Red-Green-Refactor and commits on its branch. | Wave branches committed & merged cleanly |
| **4. Verify gate** | `swarm-verifier` + `/code-review` lens | Fresh read-only agent **independently re-runs** typecheck/lint/tests, checks every spec item `PASS/FAIL`, and audits code smells. | `VERDICT: PASS` (else fix loop, **max 2 rounds**, then escalate) |
| **5. Cleanup** | `swarm-coordinator` | Archive/remove worktrees and `/tmp/kiro-swarm-<slug>.md`. | Clean branch ready for your review |

---

## 3. Roles, Tools & Model Tiers

| Agent | Tools allowed | Recommended tier | Job |
| --- | --- | --- | --- |
| `swarm-coordinator` | `*` | **Strong reasoning** | Charter extraction, slicing, wave dispatch, merging, escalation |
| `swarm-researcher` | `read`, `grep`, `glob`, `web_*` *(no write/shell)* | **Fast / efficient** | Read-only audits, Wayfinder research tickets, `file:line` findings |
| `swarm-worker` | `read`, `write`, `shell`, `grep`, `glob`, `web_*` | **Fast / efficient** | Isolated worktree edits, `/tdd`, targeted tests, branch commit |
| `swarm-verifier` | `read`, `shell`, `grep`, `glob` *(no write)* | **Strong reasoning** | Re-run checks, hunt silent failures, spec + standards verdict |

---

## 4. Copy-Paste Combo Prompts

**A. Clear a Wayfinder research ticket in parallel**
```text
/swarm audit Investigate <open Wayfinder question> across <dir-a>, <dir-b>, <dir-c>. Read-only. Return file:line evidence, trade-offs, and a recommendation to close the decision ticket.
```

**B. Design → DAG → Parallel TDD build**
```text
# Turn 1
/grill-me <describe feature>

# Turn 2 (once aligned)
/to-spec then /to-tickets with explicit blocking waves.

# Turn 3
/swarm build Execute these tickets wave by wave. Put shared contracts and repo rules on the swarm board first, isolate authoring workers in worktrees, require workers to use /tdd, and run swarm-verifier after merging each wave.
```

**C. Multi-package refactor (skip Phase 0 & 1)**
```text
/swarm migrate Replace <old-pattern> with <new-pattern> across <pkg-1>, <pkg-2>, <pkg-3>. Keep shared exports coordinator-only, isolate workers in worktrees, and verify the integrated diff with swarm-verifier.
```

**D. Hand off mid-project to a fresh session**
```text
/handoff Include the current Wayfinder map / DAG wave status and any open decisions.
```

---

## 5. Non-Negotiable Rules

1. **Decisions before parallelism** — never `/swarm build` an ambiguous spec; run `/grill-me` (or `/wayfinder`) first.
2. **Charter in every brief** — copy build/test/forbidden commands from `AGENTS.md` onto the swarm board so fresh workers don't drift.
3. **Disjoint ownership** — two authoring workers never edit the same file in the same tree.
4. **Never trust worker test claims** — `swarm-verifier` always re-runs typecheck, lint, and targeted tests on the merged diff.
5. **Cap retries at 2** — if verification fails twice, stop and escalate to you instead of burning quota.
6. **Never drop worktrees early** — only delete/archive worktrees after commits are merged and verified.
