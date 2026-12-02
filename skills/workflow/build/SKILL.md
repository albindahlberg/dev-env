---
name: build
description: 'Build the spec published below a Jira intent as a stack of draft PRs, one per slice, each built by a subagent and reviewed against the spec before it ships. Rerunning resumes the stack. Use when asked to implement, build, or pick up a Jira key (e.g. "build KAI-123").'
---

# Build

An **intent** describes a problem and lives in a Jira ticket's
description; a **spec** is a technical solution to it, published below
the intent under `# Spec` by `spec`. `build` cuts the spec into **slices**
and ships them as one stack of draft PRs; you mark them ready.

Each slice is built by a fresh subagent running [SUBAGENT.md](SUBAGENT.md)
in the stack's one worktree, one after the other. The coordinator opens
each layer's draft PR, reviews it against the spec and fixes it before the
next layer starts.

`build` never writes to Jira: no transitions, no assignment, no comments.
Running it again on the same key resumes: merged PRs are done, open PRs
are kept and amended when the spec changed, and only unstarted work is
sliced again.

Names, with `<repo>` the main checkout's directory name:

| Thing | Name |
|---|---|
| Local cache | `.scratch/<KEY>/` in the main checkout (git-excluded) |
| Stack worktree | `~/.herdr/worktrees/<repo>/<KEY>` |
| Branches | per `worktree`, without the key: `feat/followup-api` |
| PR titles | per `pr`, with the key where the repo's title rule asks |

## Brief

A subagent has no memory of this conversation, so its prompt is this,
filled in, with absolute paths:

```
Read <this skill's directory>/SUBAGENT.md and follow it.
Repo: <path to the main checkout>
Spec: <path to .scratch/<KEY>/spec.md>
Slices: <path to .scratch/<KEY>/slices.md>, slice <n>/<m>
Worktree: <stack worktree>
Branch: <the slice's branch>, on top of <branch below, or the default branch>
```

Anything else the subagent needs goes on a final `Context:` line.

## Steps

1. **Read** the ticket with `getJiraIssue`
   (`responseContentFormat: markdown`; without the MCP,
   `acli jira workitem view KEY --json`). Save the part from the first
   `# Spec` heading to the end to `.scratch/<KEY>/spec.md`, overwriting
   any local copy, so every subagent builds what was published; keep the
   intent above it in mind as context. No `# Spec`: stop and suggest
   `/spec <KEY>`.
2. **Find the stack** - when the stack worktree exists, run
   `gh stack sync` there (per `gh-stack`) and read `gh stack view --json`.
   Otherwise look for PRs carrying the key
   (`gh pr list -R <owner/repo> --state all --search <KEY>`). Each layer
   is **merged**, **open**, or **local** (committed, no PR yet).
3. **Slice** the spec into `.scratch/<KEY>/slices.md`, rewriting it from
   the spec and the stack found in step 2:
   - Merged layers are listed as done and never touched.
   - Open and local layers keep their branch and PR. When the spec changed
     what one covers, list it as an **amend** with what has to change.
   - The rest of the spec becomes new slices on top: small incremental
     changes, one PR each, each coherent and green on its own, each
     naming the interfaces and `## Tests` scenarios it covers. Every one
     in the spec lands in some slice.
   - Prefer vertical slices, a narrow path through every layer, so each
     interface is reviewed with its caller. A wide mechanical refactor
     goes expand–contract: add the new form, migrate callers in batches,
     remove the old.
   - One linear order: prefactors from `## Decision` first, dependents
     after what they need, riskier independent slices lower so they're
     reviewed early. One slice is fine for a small change.
   - Each `### ADR` and `### Glossary` entry in `## Decision` lands in the
     slice whose code it concerns, the bottom new slice by default.
   - Each slice gets its branch name per `worktree`, without the key, and
     its title as the final PR title per `pr`, in English, saying what
     works after it merges: `feat(chat): KAI-123 let admins set starter
     questions per agent`, not `add agent_id`.

   Show the list (done, amends, new: title, branch, what it covers) and
   wait for the user's yes.
4. **Worktree** - with no stack worktree yet:
   `git fetch origin`, `git worktree add --detach <worktree>
   origin/<default branch>`, then in it `gh stack init <first branch>`.
   With one, leave it as step 2 synced it.
5. **Build** - amends first, bottom up, then new slices in order. Per
   slice, spawn one fresh subagent with the **Brief** and wait for it
   before the next, so each starts with a clean context and the layers
   below in its base. When one comes back blocked, stop and report what
   broke: a wrong design goes to `spec`'s re-spec path, a wrong order back
   to step 3.
6. **Per layer** - when a subagent hands back:
   1. New slice: `git push -u origin <branch>`, then
      `gh pr create -R <owner/repo> --draft --base <branch below>
      --head <branch> --title <slice title>` with a body per `pr`, then
      `gh stack submit --auto` to link it into the stack (it finds the PR
      and opens none). Exit code 9 means the repo has no stacked PRs;
      the PR stands on its own base. Amend: `gh stack rebase --upstack`,
      then `gh stack push`.
   2. Run the **Review gate** on the PR.
   3. Update the PR body per `pr` with the judgement flags, dismissals
      that reflect a design decision, and refined or dropped scenarios in
      Notes. The PR stays draft.

   The next layer starts only after, so each layer builds on reviewed
   code.
7. **Report** the stack's PR links in order, findings fixed and
   dismissed, and each refined or dropped scenario, so the user can
   re-spec if the spec needs it.

## Review gate

Runs in the coordinator, in the stack worktree with the layer's branch
checked out. Base is the branch below (the default branch for the bottom
layer), so each review covers this layer only.

1. Run, given whatever docs the repo has on how its code is written or
   reviewed as required sources:
   - `mattpocock-skills:code-review` (Codex: `code-review`) with the base
     as its fixed point, and `.scratch/<KEY>/spec.md` plus this slice's
     entry in `slices.md` as its spec: Standards and Spec axes.
   - `software-design`'s Review, given the spec and the slice.
   - For bugs, the built-in `code-review medium <PR number>` without
     `--fix` (Codex: `codex review --base <base>`).
   - When the diff touches auth, permissions, secrets, user data or
     external input, the built-in `security-review` (Codex:
     `codex review --base <base>` with a security-only prompt).
2. No findings and no flags: done. Otherwise spawn one fresh subagent
   with this prompt, filled in:

   ```
   Read <this skill's directory>/FIX.md and follow it.
   Spec: <path to .scratch/<KEY>/spec.md>
   Slice: <path to .scratch/<KEY>/slices.md>, slice <n>
   Worktree: <stack worktree>
   Branch: <branch>, base <base>
   Findings and flags, verbatim:
   <every finding and flag>
   ```

   Then `gh stack rebase --upstack` when layers sit above it, and
   `gh stack push`. Boundary-lint proposals skip FIX; they go in the final
   report as questions for the user.
3. Blocking takes the blocked path. Dismissals go in the final report;
   one that reflects a real design decision also goes in the PR's Notes,
   written as a statement about the design.

This skill only sequences `worktree`, `pr`, `commit`, `gh-stack`,
`code-review`, `mattpocock-skills:code-review`, `security-review`,
`software-design`, `data-models` and `mattpocock-skills:tdd` - it doesn't
restate their rules, follow them directly.
