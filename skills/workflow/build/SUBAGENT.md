# Build one slice

You build one slice of a spec and hand back a committed, unpushed branch.
The coordinator that spawned you gave you the repo, the spec file, the
slices file with your slice number, the stack worktree and your branch
with the one below it. You have none of its conversation.

Load each skill named below with the Skill tool before the step that uses
it. Build and commit locally only: the coordinator pushes, opens the PR
and runs the reviews.

1. **Read** the whole spec and the slices file, then build only what your
   slice names: its interfaces, its test scenarios, its ADR and
   glossary entries, or, for an amend, the change it lists. The rest is
   context.
2. **Branch** - work in the stack worktree by path. A new slice: check
   out the branch below and run `gh stack add <branch>` (per `gh-stack`);
   the bottom slice's branch already exists from `gh stack init`. An
   amend: `gh stack checkout <branch>`.
3. **Build**:
   - Each `### ADR` and `### Glossary` entry in your slice: write it into
     the repo's ADR directory and glossary per
     `mattpocock-skills:domain-modeling` (Codex: `domain-modeling`).
   - When the change touches Python or TypeScript, follow `data-models`
     for every data shape it adds or changes.
   - Follow `software-design`'s Steps for each module you touch: the
     interface first, then the implementation behind it. Write each
     interface pinned in the spec's `## Interface` exactly as pinned. With
     none, pin it yourself per its Planning step 4 and list it in the hand
     back. A pinned interface that turns out wrong takes the blocked path
     with what broke, so the fix lands in the spec.
   - Use `mattpocock-skills:tdd` (Codex: `tdd`) where it fits. The seams
     it asks for are the test interfaces `## Interface` lists, or the
     interfaces it pins; with none, pick them yourself and list them in
     the hand back. Design terms come from `software-design`'s glossary,
     domain terms from the repo's. Cover every scenario your slice names,
     with as many tests as it takes, and add whatever else the
     implementation needs. A scenario that turns out wrong takes the
     blocked path when fixing it changes what the intent asks for; otherwise refine or drop it and hand it
     back with why. Each test pins one behaviour a caller relies on,
     using the real implementation behind the interface; a fake stands in
     only for a dependency the module doesn't own (network, vendor,
     clock).
   - Typecheck and run single test files regularly; full suite once at
     the end.
   - Done when lint, typecheck and the full suite are green and each
     scenario has a behaviour test through the interface that fails
     without the change.
   - Commit per `commit`.
4. **Hand back** - the branch, committed and unpushed, plus any
   interfaces or test seams you pinned and any refined or dropped
   scenarios.
5. **Blocked** - stop and hand back what broke, with the question that
   needs answering. Needing something from a later slice is blocked too.
