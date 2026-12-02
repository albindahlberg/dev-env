---
name: build
description: 'Build the spec appended to a Jira intent as a PR stack, one PR per slice, or implement GitHub issues in parallel, each in its own worktree with a draft PR. Use when asked to implement, build, fix, or pick up a Jira key or issue numbers (e.g. "build KAI-123", "build #45 and #46").'
---

# Build

An **intent** describes a problem and lives in a Jira ticket's
description; a **spec** is a technical solution to it, appended below the
intent by `spec`. Two inputs:

- **A Jira key** (`KAI-123`) whose description holds an intent and its
  spec: built as one PR stack, see **Stack mode**.
- **GitHub issue numbers**: one subagent per issue, in parallel, see
  **Issue mode**.

Each subagent runs [SUBAGENT.md](SUBAGENT.md) for one slice or issue,
isolated in its own worktree. Nothing reaches GitHub until it has passed
the **Review gate**: subagents build and commit locally, and the
coordinator reviews, fixes and ships.

## Brief

A subagent has no memory of this conversation, so its prompt is this,
filled in, with absolute paths:

```
Read <this skill's directory>/SUBAGENT.md and follow it.
Repo: <path to the main checkout>
```

plus, in Stack mode:

```
Spec: <path to .scratch/<KEY>/spec.md>
Slices: <path to .scratch/<KEY>/slices.md>, slice <n>/<m>
Intent: <Jira key>
Stack worktree: <path>
Top branch: <branch>
```

or, in Issue mode:

```
Issue: #<N> in <owner/repo>
```

Anything else the subagent needs goes on a final `Context:` line. The
pipeline itself stays in the file.

## Stack mode

1. **Read** the intent with the Atlassian MCP `getJiraIssue` (or
   `acli jira workitem view KEY --json`) and save its whole description,
   intent and spec, to `.scratch/<KEY>/spec.md`, overwriting any local
   draft, so every subagent builds what was published. A description
   without a `# Spec` section is an intent only: stop and suggest
   `/spec <KEY>`.
2. **Claim** - assign the intent to the user and move it to the
   project's in-progress status (`listJiraIssueTransitions`, then
   `transitionJiraIssue`), unless it is assigned to someone else: then
   stop and ask.
3. **Slice** the spec into `.scratch/<KEY>/slices.md`: small incremental
   changes, one PR each, together one stack that delivers the spec. Each
   is coherent and green on its own and names the interfaces and test
   scenarios it covers; every one in the spec lands in some slice.
   - Prefer vertical slices, a narrow path through every layer, so each
     interface is reviewed with its caller.
   - A wide mechanical refactor goes expand–contract: add the new form,
     migrate callers in batches, remove the old.
   - One linear order: prefactors from `## Decision` first, dependents
     after what they need, riskier independent slices lower so they're
     reviewed early. One slice is fine for a small change.
   - Title each with what works after it merges: `Admin skapar
     startfrågor per basagent`, not `Lägg till agent_id`.

   Show the list (title, what it covers) and wait for the user's yes.
4. **Stack worktree** - when `docs/<KEY>-decisions` exists on origin,
   fetch it, create the stack's worktree on it per `worktree` (existing
   branch, no `-b`) and adopt it as the bottom layer with
   `gh stack init <branch>` (per `gh-stack`). It was settled in `spec`,
   so it skips the Review gate.
   **Resuming** after a re-spec: slices already with a PR are
   shipped; check out the stack's top shipped branch and
   `gh stack checkout <branch>`, re-slice the unshipped part of the spec
   on top of it, and continue.
5. One fresh subagent per slice, **sequentially**: wait for each before
   spawning the next, so every agent starts with a clean context and the
   previous layers in its base branch. When one comes back blocked, stop
   the stack and report what broke: a wrong design goes to `spec`'s
   re-spec path, a wrong order back to step 3.
6. **Per layer** - when a layer hands back, run the **Review gate** on it,
   then:
   1. `gh stack submit --auto`. If it fails because the repo has no
      stacked PRs, `git push` the branch and
      `gh pr create --draft --base <layer below>` instead.
   2. `gh pr edit` the layer's title and body per `pr`, linking the
      intent, with the judgement flags and scenario changes in Notes.

   The next layer starts only after, so each layer builds on reviewed
   code.
7. **Report** the stack's PR links in order, plus findings fixed and
   dismissed, and each refined or dropped scenario so the user can
   update the spec.

## Issue mode

1. For each issue number, `gh issue view N` first: confirm it exists and
   isn't already `agent:working`/assigned to someone else. Skip and
   report any that fail this check.
2. Discover (and create missing) status labels per the `issue` skill
   here, once, so subagents don't race.
3. Launch the remaining issues as parallel `general-purpose` subagents,
   one per issue, in a single message, each with the **Brief**.
4. As each hands back its branch, run the **Review gate**, then push it
   and open the PR **as draft** (`gh pr create --draft`), title and body
   per `pr`, body with `Closes #N` and each judgement flag in Notes with
   its `file:line` and trade-off, written as an open design question.
5. Swap the issue label **working -> review** (`issue` skill) and comment
   on the issue with the PR link.
6. Report per issue: PR link plus findings fixed and dismissed, or the
   blocked/skip reason.

## Review gate

Runs in the coordinator on the local branch, before anything is pushed.

1. Run these on the branch's diff against its base (in a stack, the layer
   below, so each review covers this layer only):
   - the built-in `code-review <branch>`, without `--fix`, for bugs;
   - `mattpocock-skills:code-review` with the base as its fixed point and
     the spec and the slice (or the issue) as its spec;
   - `software-design`'s Review, given the spec (or issue).

   When the diff touches auth, permissions, secrets, user data or external
   input, also run the built-in `security-review` from the branch's
   worktree. Give every review whatever docs the repo has on how its code
   is written or reviewed, as required sources. They spawn their own
   subagents, which a subagent can't, so they run here.
2. No findings and no flags: ship. Otherwise spawn one fresh subagent with
   this prompt, filled in:

   ```
   Read <this skill's directory>/FIX.md and follow it.
   Spec: <spec path and slice, or Issue: #<N> in <owner/repo>>
   Worktree: <path>
   Branch: <branch>, base <base>
   Findings and flags, verbatim:
   <every finding and flag>
   ```
   Boundary-lint proposals skip FIX; they go in the final report as
   questions for the user.
3. Blocking takes the blocked path instead of shipping. Dismissals go in
   the final report only; one that reflects a real design decision also
   goes in the PR body's Notes (per `pr`), written as a statement about
   the design.

This skill only sequences `issue`, `worktree`, `pr`, `commit`, `gh-stack`,
`code-review`, `mattpocock-skills:code-review`, `security-review`,
`software-design`, `data-models` and `mattpocock-skills:tdd` - it doesn't
restate their rules, follow them directly.
