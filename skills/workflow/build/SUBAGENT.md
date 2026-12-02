# Build one slice or issue

You build one spec slice or one GitHub issue and hand back a committed,
unpushed branch. The coordinator that spawned you gave you either a spec
file, a slices file with your slice number, a Jira key, the stack worktree
and top branch, or an issue number. You have none of its conversation.

Load each skill named below with the Skill tool before the step that uses
it. Build and commit locally only: the coordinator pushes, opens the PR
and runs the reviews.

1. **Read** - a slice: read the whole spec and the slices file, then build
   only the interfaces and scenarios your slice names; the rest is
   context. An issue: `gh issue view N` for title, body and
   comments, then follow the `issue` skill's "Working an issue" section:
   discover the repo's status labels and swap **ready -> working** (or
   just add working if the issue lacks ready but was explicitly named).
2. **Worktree** - a slice: work in the stack's worktree and add your
   branch on top with `gh stack add <branch>` (per `gh-stack`), named per
   `worktree` with the key, e.g. `feat/KAI-123-short-desc`. With no stack
   worktree yet, create it per `worktree` and run `gh stack init <branch>`
   instead. An issue: create branch and worktree per `worktree`, e.g.
   `fix/N-short-desc` -> worktree `fix-N-short-desc`.
3. **Build**, inside that worktree:
   - When the change touches Python or TypeScript, follow `data-models`
     for every data shape it adds or changes.
   - Follow `software-design`'s Steps for each module you touch: the
     interface first, then the implementation behind it. With a pinned
     interface in the spec's (or issue's) `## Interface`, write it exactly as
     pinned, its one-line description as the interface comment. With
     none, pin the interface yourself per its Planning step 4 and list it
     in the hand back. A pinned interface that turns out wrong takes the
     blocked path (step 5) with what broke, so the fix lands in the spec.
   - Use `mattpocock-skills:tdd` where it fits. The seams it asks for are
     the test interfaces `## Interface` lists, already confirmed by
     the user in `spec`; with none, pick them yourself and list them in
     the hand back. Design terms come from `software-design`'s glossary.
     Cover every `## Tests` scenario your slice names, with as many tests as it
     takes, and add whatever else the implementation needs. A scenario
     that turns out wrong takes the blocked path when fixing it changes
     what the intent asks for; otherwise refine or drop it and return it
     for the PR's Notes, with why. Each test pins one behaviour a caller
     relies on, using the real implementation behind the interface; a
     fake stands in only for a dependency the module doesn't own
     (network, vendor, clock). Domain terms live in the repo's glossary
     (`GLOSSARY.md` unless the repo uses another file).
   - Typecheck and run single test files regularly; full suite once at
     the end.
   - Done when lint, typecheck and the full suite are green and each
     scenario has a behaviour test through the interface that fails
     without the change.
   - Leave reviews to the coordinator.
   - Commit to the branch (per `commit`).
4. **Hand back** - the branch name and worktree path with the branch
   committed and unpushed, plus any refined or dropped scenarios.
5. **Blocked/failure** - a slice: stop and hand back what broke, with
   the question that needs answering; "the slice order is wrong" (you
   need something from a later slice) is also blocked. An issue: follow
   the `issue` skill's blocked path: post the blocked comment, swap
   **working -> blocked**, and stop without touching the others.
