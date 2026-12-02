---
name: spec
description: 'Spec an intent: read the intent in a Jira ticket and the codebase, grill the user on the problem until it can be specced, then on flagged risks and open design decisions (recording ADRs and glossary terms), draft the spec locally, iterate on it, and append it to the ticket below the intent, ready for `build`. Trigger: "spec", "spec KAI-123", "write the spec for", or /spec.'
---

# Spec

An **intent** describes a problem; a **spec** is a technical solution to
it. Input: a Jira key whose description holds the intent (from `intent`
or written by a colleague). Output: a spec appended below the intent,
which a colleague can review and a fresh agent can build from, with no
design decision left open. It says what to build, not how to sequence the
work: slicing into PRs is `build`'s job.

A spec is strategic: it solves the intent's problem and leaves the design
better for the next change. It pins every module interface the change
adds or changes, and leaves each module's implementation to `build`.

The draft lives at `.scratch/<KEY>/spec.md` in the repo (add `.scratch/`
to `.git/info/exclude` when it isn't ignored). After publishing, Jira is
the source of truth.

1. **Research** - before asking anything, read the intent, the ticket's
   comments, parent and linked tickets (Atlassian MCP `getJiraIssue`, or
   `acli jira workitem view KEY --json`), `CLAUDE.md` / `AGENTS.md`, the
   glossary (`GLOSSARY.md`, or the file the repo uses, such as
   `CONTEXT.md`), existing ADRs, and the code the change touches
   (sub-agents for broad sweeps). Run `software-design`'s Planning steps
   1–2 (owner, ground check). List, for the grill:
   - **Problem gaps** - what the intent leaves unclear about who hurts,
     what better looks like, and the constraints. An intent that is only
     a title has many; a detailed one may have none.
   - **Flagged risks** - conflicts with repo conventions, security, or
     existing ADRs; plus risky or ambiguous calls.
   - **Design health** - each touched module's concern in one sentence
     and its change and deletion tests (`software-design`), then the
     module judged fit to build on, or the prefactor it needs first, with
     the red flags and co-change evidence.
   - **Open decisions** - which module interfaces the change adds or
     changes, which module owns each, data flow. Each with the real
     options, the tradeoff between them (complexity, performance, risk,
     migration effort, how hard to reverse), and your recommended answer.

   Done when every touched module has a design-health verdict and every
   open decision its options, tradeoffs and a recommended answer.

2. **Grill** - first create the decisions worktree:
   `git worktree add <dir> -b docs/<KEY>-decisions`, `<dir>` placed and
   named per `worktree`. Every ADR and glossary edit from here on is
   written there. Call the Skill tool for `mattpocock-skills:grilling`
   and `mattpocock-skills:domain-modeling` (Codex: `grill-me`), asking
   through the picker per [Grilling](#grilling). Seed the design tree in
   this order, so the problem is settled before the design:
   1. **Problem** - only the gaps, and only until the technical parts can
      be specced. Problem space, no solutions.
   2. **Flagged risks.**
   3. **Design health** - per touched module: build on it as is, or a
      prefactor first.
   4. **Investment** - how much of the change improves the design versus
      solving the problem.
   5. **Module interfaces** - run `software-design`'s Planning step 3
      (design it twice) for each added or changed interface; each sketch
      set is one question. Before asking it, open the `show-me` preview
      with one section per option: the interface, one call site, what it
      hides, what it buys and costs, the module shape before and after,
      and a table comparing them with your recommendation. Re-run the
      preview as answers land; then pin the winner per Planning step 4.
      Settle error modes and hard cases here, so `## Tests` only restates
      what was decided.
   6. **The rest.**

   Record each resolved decision that meets domain-modeling's ADR bar as
   an ADR, and rejected alternatives below that bar in `## Decision`, each
   with the tradeoff that ruled it out; new terms go in the glossary, as
   you go. If the grill shows the intent holds more than one independent
   behaviour, stop and propose splitting it into separate intents (per
   `intent`) instead of speccing both.

3. **Write** - once the tree is empty, write `.scratch/<KEY>/spec.md` in
   the intent's language, human part first so a reviewer can stop after
   `## Decision`:

   ```md
   # Spec

   ## Problem        <!-- only what the grill added to the intent; drop if nothing -->
   ## Decision       <!-- chosen design, tradeoffs it accepts, rejected options -->
   ## Overview       <!-- the smallest visual of what changes -->
   ## Interface      <!-- per added or changed interface: owned concern, allowed importers, pinned interface, test interfaces -->
   ## Tests          <!-- key scenarios per test interface -->
   ## Out of scope   <!-- drop if empty -->
   ## Open questions <!-- drop if empty -->
   ```

   - **Prefactors** - a module judged unfit to build on gets its
     prefactor in `## Decision`, as a design change, not a step.
   - **Interface** - per added or changed interface, from
     `software-design`'s Planning step 4: the owning module, its concern,
     allowed importers (including modules the change touches only inside),
     the pinned interface, and the interfaces tests go through.
   - **Tests** - the scenarios that matter most, grouped by test
     interface: the situation and what a caller sees. Main path first,
     then the edge cases the interface pins. Behaviour, not test names or
     code. `build` adds whatever else the implementation needs.
   - **Visuals** - call the Skill tool for `show-me` and use its smallest
     fitting shape wherever it reads faster than prose. Trees, `diff`
     blocks and tables go in as they are; Mermaid is published as an
     image per step 5.

   Open the draft in the `show-me` preview. Iterate on feedback,
   re-running the preview, until the user says to publish.

4. **Commit decisions** - in the decisions worktree, commit the ADR and
   glossary changes (per `commit`), push the branch, then
   `git worktree remove <dir>` so `build` can check it out as the base of
   its work. Link the ADRs by path in `## Decision`.

5. **Publish** - append the spec to the ticket description, through the
   Atlassian MCP (`acli` can't embed images). Everything above the spec
   (the intent and any other text) stays exactly as it is:
   1. Render each Mermaid block to PNG:
      `npx -y @mermaid-js/mermaid-cli -i <block>.mmd -o .scratch/<KEY>/<name>.png`.
   2. Upload each with `uploadAttachmentToJiraIssue`, phase 1 only, to
      get its file id.
   3. Convert the spec to HTML per the guide from `getContentFormatGuide`
      for `editJiraIssue`. Each Mermaid block becomes its image as a
      media node, followed by an expand titled `Diagramkälla` holding the
      Mermaid source, so agents read the source.
   4. Read the current description with `getJiraIssue`
      (`responseContentFormat: html`). Keep everything before an existing
      `# Spec` heading (all of it when there is none), then a horizontal
      rule, then the spec. Write it back with `editJiraIssue`
      (`contentFormat: html`), read it again, and check the text above the
      spec is unchanged and every section and image is there.

   A later change edits `.scratch/<KEY>/spec.md` and publishes again the
   same way, replacing only the spec part.

6. **Hand off** - the ticket link; the user pings a colleague for review
   when they want one. The next step is `/build <KEY>`.

## Re-spec

When `build` stopped, read its report first; it says what broke. Grill
only the decisions it reopens. Check out the existing decisions branch
(`git fetch origin docs/<KEY>-decisions`, then
`git worktree add <dir> docs/<KEY>-decisions`, no `-b`) and record
changes there. Edit the spec, push, remove the worktree, and publish
again; `build` re-plans the unshipped work.

## Grilling

Ask each round through the **AskUserQuestion** picker instead of a text
block:

- One frontier decision per `questions` entry; `header` a topic of at
  most 12 characters; the full question with its context.
- 2-4 mutually exclusive `options`, your recommendation first with
  "(Recommended)" in its label and the tradeoff in each `description`.
  Never add your own "Other".
- More than 4 questions in a round: several calls, still one round.
- A question that doesn't reduce to 2-4 concrete options is asked as
  plain text. No picker (Codex): numbered plain-text questions, each with
  a recommended answer.
