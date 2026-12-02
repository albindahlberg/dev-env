---
name: spec
description: 'Spec a Jira ticket: read the ticket and the codebase, grill the user on the problem until it can be specced, then on flagged risks and open design decisions (recording ADRs and glossary terms), draft the spec locally, iterate on it, and publish it as the ticket description ready for `build`. Trigger: "spec", "spec KAI-123", "write the spec for", or /spec.'
---

# Spec

Input: a Jira key (from `intent` or written by a colleague). Output: the
ticket's description replaced by a spec that a colleague can review and a
fresh agent can build as a PR stack, with no design decision left open.

A spec is strategic: it solves the ticket and leaves the design better for
the next change. It pins every module interface the change adds or
changes, and leaves each module's implementation to `build`.

The draft lives at `.scratch/<KEY>/spec.md` in the repo (add `.scratch/`
to `.git/info/exclude` when it isn't ignored). After publishing, Jira is
the source of truth.

1. **Research** - before asking anything, read the ticket, its comments,
   parent and linked tickets (Atlassian MCP `getJiraIssue`, or
   `acli jira workitem view KEY --json`), `CLAUDE.md` / `AGENTS.md`, the
   glossary (`GLOSSARY.md`, or the file the repo uses, such as
   `CONTEXT.md`), existing ADRs, and the code the change touches
   (sub-agents for broad sweeps). Run `software-design`'s Planning steps
   1–2 (owner, ground check). List, for the grill:
   - **Problem gaps** - what the ticket leaves unclear about who hurts,
     what better looks like, and the constraints. A ticket that is only a
     title has many; a detailed one may have none.
   - **Flagged risks** - conflicts with repo conventions, security, or
     existing ADRs; plus risky or ambiguous calls.
   - **Design health** - each touched module's concern in one sentence
     and its change and deletion tests (`software-design`), then the
     module judged fit to build on, or the prefactor it needs first, with
     the red flags and co-change evidence.
   - **Open decisions** - which module interfaces the change adds or
     changes, which module owns each, data flow, how to slice it. Each
     with the real options, the tradeoff between them (complexity,
     performance, risk, migration effort, how hard to reverse), and your
     recommended answer.

   Done when every touched module has a design-health verdict and every
   open decision its options, tradeoffs and a recommended answer.

2. **Grill** - first create the decisions worktree:
   `git worktree add <dir> -b docs/<KEY>-decisions`, `<dir>` placed and
   named per `worktree`. Every ADR and glossary edit from here on is
   written there. Call the Skill tool for `mattpocock-skills:grilling`
   and `mattpocock-skills:domain-modeling` (Codex: `grill-me`), asking
   through the picker per [Grilling](#grilling). Seed the design tree in
   this order, so the shape is settled before the work is cut up:
   1. **Problem** - only the gaps, and only until the technical parts can
      be specced. Problem space, no solutions.
   2. **Flagged risks.**
   3. **Design health** - per touched module: build on it as is, or a
      prefactor slice first.
   4. **Investment** - how much of the stack improves the design versus
      delivering the ticket.
   5. **Module interfaces** - run `software-design`'s Planning step 3
      (design it twice) for each added or changed interface; each sketch
      set is one question. Before asking it, open the `show-me` preview
      with one section per option: the interface, one call site, what it
      hides, what it buys and costs, the module shape before and after,
      and a table comparing them with your recommendation. Re-run the
      preview as answers land; then pin the winner per Planning step 4.
      Settle error modes and hard cases here, so `## Tests` only restates
      what was decided.
   6. **Slicing and the rest.**

   Record each resolved decision that meets domain-modeling's ADR bar as
   an ADR, and rejected alternatives below that bar in `## Decision`, each
   with the tradeoff that ruled it out; new terms go in the glossary, as
   you go. If the grill shows the ticket holds more than one independent
   behaviour, stop and propose splitting it in Jira (per `intent`)
   instead of speccing both.

3. **Write** - once the tree is empty, write `.scratch/<KEY>/spec.md` in
   the ticket's language, human part first so a reviewer can stop after
   `## Decision`:

   ```md
   # Spec: <KEY> <title>

   ## Problem        <!-- the ticket's own text, kept, plus what the grill added -->
   ## Decision       <!-- chosen design, tradeoffs it accepts, rejected options -->
   ## Overview       <!-- the smallest visual of what changes -->
   ## Slices
   ### 1. <what works after it merges>
   #### Interface    <!-- owned concern, allowed importers, pinned interface, test interfaces -->
   #### Tests        <!-- key scenarios -->
   ### 2. ...
   ## Out of scope   <!-- drop if empty -->
   ## Open questions <!-- drop if empty -->
   ```

   - **Slices** - small incremental changes, one PR each, together one PR
     stack that solves the ticket. Each is coherent and green on its own.
     Prefer vertical slices, a narrow path through every layer, so each
     interface is reviewed with its caller. A wide mechanical refactor
     goes expand–contract: add the new form, migrate callers in batches,
     remove the old. One linear order: prefactor slices first, dependents
     after what they need, riskier independent slices lower. One slice is
     fine for a small change. Title each with what works after it merges:
     `Admin skapar startfrågor per basagent`, not `Lägg till agent_id`.
   - **Interface** - per slice, from `software-design`'s Planning step 4:
     the owning module, its concern, allowed importers (including modules
     the slice changes only inside), the pinned interface, and the
     interfaces tests go through.
   - **Tests** - per slice, the scenarios that matter most, grouped by
     test interface: the situation and what a caller sees. Main path
     first, then the edge cases the interface pins. Behaviour, not test
     names or code. `build` adds whatever else the implementation needs.
   - **Visuals** - call the Skill tool for `show-me` and use its smallest
     fitting shape wherever it reads faster than prose. Trees, `diff`
     blocks and tables go in as they are; Mermaid is published as an
     image per step 5.

   Open the draft in the `show-me` preview; in chat give only the slice
   list. Iterate on feedback, re-running the preview, until the user says
   to publish.

4. **Commit decisions** - in the decisions worktree, commit the ADR and
   glossary changes (per `commit`), push the branch, then
   `git worktree remove <dir>` so `build` can check it out as the bottom
   of the stack. Link the ADRs by path in `## Decision`.

5. **Publish** - replace the ticket description with the spec, through
   the Atlassian MCP (`acli` can't embed images):
   1. Render each Mermaid block to PNG:
      `npx -y @mermaid-js/mermaid-cli -i <block>.mmd -o .scratch/<KEY>/<name>.png`.
   2. Upload each with `uploadAttachmentToJiraIssue`, phase 1 only, to
      get its file id.
   3. Convert the spec to HTML per the guide from `getContentFormatGuide`
      for `editJiraIssue`. Each Mermaid block becomes its image as a
      media node, followed by an expand titled `Diagramkälla` holding the
      Mermaid source, so agents read the source.
   4. `editJiraIssue` with `contentFormat: html`, then read it back with
      `getJiraIssue` and check every section and image is there.

   A later change edits `.scratch/<KEY>/spec.md` and publishes again the
   same way.

6. **Hand off** - the ticket link and the slice list; the user pings a
   colleague for review when they want one. The next step is
   `/build <KEY>`.

## Re-spec a blocked ticket

When `build` stopped on a slice, read its report first; it says what
broke. Grill only the decisions it reopens. Check out the existing
decisions branch (`git fetch origin docs/<KEY>-decisions`, then
`git worktree add <dir> docs/<KEY>-decisions`, no `-b`) and record
changes there. Edit unshipped slices in the spec, add new ones above the
shipped ones, keep shipped ones as they are, renumber, push, remove the
worktree, and publish again.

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
