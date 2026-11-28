# Swarm Charter (Template)

Drop this file into `.kiro/steering/swarm-charter.md` (or fold it into `AGENTS.md`) so the coordinator and every fresh-context worker share the same ground truth.

## Verification Commands

- **Build / Codegen:** `<e.g. npm run build>`
- **Typecheck:** `<e.g. npm run typecheck>`
- **Lint:** `<e.g. npm run lint -- <changed-files>>`
- **Targeted Tests:** `<e.g. npx vitest run <test-file>>`
- **Forbidden Commands:** `<e.g. never run full test suite locally; never restart production daemon>`

## Ownership & Shared Files

- **Coordinator-only files (workers DO NOT EDIT):** `<e.g. package.json, lockfiles, shared protocol schemas, root barrel exports>`
- **Slice boundaries:** `<e.g. packages/server, packages/app, packages/cli, docs>`

## Coding Conventions

- `<Key convention 1>`
- `<Key convention 2>`

## Definition of Done

1. Worker edits stay strictly within assigned paths.
2. Targeted typecheck, lint, and tests pass inside the worker's worktree.
3. Changes are committed cleanly on the worker's branch (never pushed).
4. Independent `swarm-verifier` re-runs verification on the integrated diff and returns `VERDICT: PASS`.
