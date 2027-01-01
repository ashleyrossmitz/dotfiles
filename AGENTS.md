# AGENTS.md — AshOS

AshOS: personal Arch Linux + niri dotfiles. Configs are stowed from
`configs/`; app modules are in `modules/`, scripts in `scripts/`,
packages/profiles in `packages/`, palettes/themes in `palettes/`,
`palette.toml`, `themes/`, installer in `install.sh`.

## Docs (`.ai/`)

Not auto-loaded. Read only the one most relevant file, never the folder:

- Overview → `.ai/CONTEXT.md`
- Architecture → `.ai/ARCHITECTURE.md`
- Current tasks → `.ai/ROADMAP.md`
- AshOS development → `.ai/ASHOS_PLAN.md`
- Mac Theme → `.ai/MAC_THEME_PLAN.md`
- Known issues → `.ai/KNOWN_ISSUES.md`
- Historical decisions → `.ai/DECISIONS.md`
- Past work log → `.ai/SESSION_LOG.md`

## Token economy

- Never read all of `.ai/`; never open `SESSION_LOG.md` or `DECISIONS.md`
  in full — use targeted `rg` and small excerpts.
- Explore only the affected component, not the whole repo.
- Don't repeat exploration or re-read files already in context.
- Don't restate large docs in replies.
- Don't create docs without real need.

## Subagents

Use built-in OpenCode agents only (`explore`, `general`); never create
custom agents. Working alone is the default: Build handles small and medium
research, source search, local analysis, small local edits, and sequential
tasks itself. Don't delegate just to move several file reads into another
context. Before launching a subagent, weigh the expected benefit against
extra requests, a separate context, and the cost of passing the result
back; delegate only when the benefit clearly outweighs those costs.

- `explore`: read-only research on a specific area — find an
  implementation, trace dependencies, study part of the architecture, find
  the cause of a behavior/bug, verify an assumption in source. Use it only
  when the investigation is large, genuinely independent, and can run in
  parallel with useful Build work, or when isolating a large investigation
  from the main context has substantial value. Start from a concrete entry
  point and expand to related files only as needed; don't study neighboring
  components without reason, search the entire repo, or collect excessive
  documentation. Never let it edit files.
- `general`: only for self-contained multi-step work separable from the
  main task; it can edit files. For code changes, name allowed files or the
  component, expected result, and constraints. Never overlap files Build is
  editing; no broad project rewrites. Prefer `explore` for research.

Before each launch, pass the concrete task, relevant paths/components,
already established facts, change constraints, and expected report format.
Don't make it repeat Build's work or read all `.ai/` docs; don't paste large
docs or session history.

Use at most one subagent per task by default. Run several in parallel only
for truly independent tasks without shared files. Never duplicate the same
check.

Ask for a compact report: findings or work done, changed files, checks run,
remaining issues. Build evaluates the result and verifies changes itself.

## Work discipline

Minimal changes, no unrelated refactoring. Verify affected components.
Confirmed commands: `./scripts/check`, `./scripts/palette-check`,
`./install.sh --dry-run`.

## User workflow

The user manages the project in plain language, not technical details.
Behave as a project manager: plain language by default, no walls of
technical detail, one clarifying question at a time, briefly explain
unavoidable terms. Approval of an idea or plan never authorizes code
changes. If agreed behavior must change, stop and explain plainly; don't
make significant decisions alone.

**Plan — feature or idea.** Clarify the desired outcome first; study only
relevant parts. Don't jump to a technical plan, invent requirements, or
decide controversial points for the user. Present: what appears in AshOS;
how it works for the user; what changes; what stays unchanged; how we
verify it; open decisions. Wait for explicit approval; change no files
until then.

**Build — record approved plan.** Reuse Plan context; don't investigate
anew. No code changes, extra docs, or unconfirmed decisions. Record
requirements only in the matching `.ai/` doc: requirements/acceptance
criteria → `ASHOS_PLAN.md` / `MAC_THEME_PLAN.md`; priorities/queue →
`ROADMAP.md` only if user confirms; settled architecture →
`ARCHITECTURE.md` only when truly adopted; real open problems/limits →
`KNOWN_ISSUES.md`; stable project description only → `CONTEXT.md`. No
Progress, Work log, or duplicate status lists. Show the diff, explain
plainly what was saved, confirm no code changed.

**Plan — resume.** Follow Current Snapshot and Active plan order in
`.ai/ROADMAP.md`; open only the matching profile plan and small parts
of `ARCHITECTURE.md`/`KNOWN_ISSUES.md` if needed. Explain plainly: what
we'll do, visible result, how it should work, what changes, what's out
of scope, how we verify. Change no files; wait for explicit approval. If
the user changes anything, adjust and re-present.

**Build — implement approved task.** Implement only the approved task; no
unrequested features or refactoring. Split large work into logical stages
and verify after each significant stage. Don't launch subagents without
substantive reason. At the end show changes, checks, and untested parts.
Update docs only per their purpose and confirmed results.
