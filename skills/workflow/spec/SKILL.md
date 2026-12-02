---
name: spec
description: 'Spec an intent: read the intent in a Jira ticket and the codebase, grill the user on the problem until it can be specced, then on flagged risks and open design decisions, draft the spec locally, iterate on it, and publish it below the intent, ready for `build`. Rerunning replaces the published spec. Trigger: "spec", "spec KAI-123", "write the spec for", or /spec.'
---

# Spec

An **intent** describes a problem; a **spec** is a technical solution to
it. Input: a Jira key whose description holds the intent (from `intent`
or written by a colleague). Output: a `# Spec` section below the intent,
which a colleague can review and a fresh agent can build from, with no
design decision left open. It says what to build, not how to sequence the
work: slicing into PRs is `build`'s job.

A spec is strategic: it solves the intent's problem and leaves the design
better for the next change. It pins every module interface the change
adds or changes, and leaves each module's implementation to `build`.

Jira is the source of truth. `.scratch/<KEY>/` in the repo is a local
cache (add `.scratch/` to `.git/info/exclude` when it isn't ignored);
every run rebuilds it from Jira. Running `spec` again on the same key
replaces the published `# Spec` and nothing else.

Jira operations go through the Atlassian MCP. `getJiraIssue` and
`editJiraIssue` are direct tools; anything else (`getContentFormatGuide`,
`uploadAttachmentToJiraIssue`) is found with `discover` and run with
`executeRead` / `executeWrite`, passing `cloudId` (from
`getAccessibleAtlassianResources`) as a top-level argument.

1. **Research** - before asking anything, read the ticket with
   `getJiraIssue` (`responseContentFormat: markdown`), its comments,
   parent and linked tickets, `CLAUDE.md` / `AGENTS.md`, the glossary
   (`GLOSSARY.md`, or the file the repo uses, such as `CONTEXT.md`),
   existing ADRs, and the code the change touches (sub-agents for broad
   sweeps). Split the description at a `# Spec` heading: above is the
   intent, below is an earlier spec. Save an earlier spec to
   `.scratch/<KEY>/spec.md`, overwriting any local copy, and treat it and
   comments after it as review feedback to grill on. Run
   `software-design`'s Planning steps 1–2 (owner, ground check). List,
   for the grill:
   - **Problem gaps** - what the intent leaves unclear about who hurts,
     what better looks like, and the constraints.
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

2. **Grill** - call the Skill tool for `mattpocock-skills:grilling` and
   `mattpocock-skills:domain-modeling` (Codex: `grilling` and
   `domain-modeling`), asking per [Grilling](#grilling). Seed the design
   tree in this order, so the problem is settled before the design:
   1. **Problem** - only the gaps, and only until the technical parts can
      be specced. Problem space, no solutions.
   2. **Flagged risks.**
   3. **Design health** - per touched module: build on it as is, or a
      prefactor first.
   4. **Investment** - how much of the change improves the design versus
      solving the problem.
   5. **Module interfaces** - run `software-design`'s Planning step 3 for
      each added or changed interface: at least two genuinely different
      designs, three when the design space is wide; each set is one
      question. Before asking it, open the `show-me` preview with one
      section per option: the interface, one call site, what it hides,
      what it buys and costs, and the module shape before and after, plus
      whichever of these the option changes: a before/after dependency
      graph of the modules it touches, the data shapes it adds or changes
      (per `data-models`), and a `diff` of an existing interface or flow.
      End with a table comparing the options and your recommendation.
      Re-run the preview as answers land; then pin the winner per Planning
      step 4. Settle error modes and hard cases here, so the test scenarios
      only restate what was decided.
   6. **The rest.**

   Domain-modeling's ADR bar and glossary rules decide what is recorded,
   but nothing is written to the repo here: each decision goes in
   `## Solution`, and `build` writes the ADR and glossary files. If the
   grill shows the intent holds more than one independent behaviour, stop
   and propose splitting it into separate intents (per `intent`) instead
   of speccing both.

3. **Write** - once the tree is empty, write `.scratch/<KEY>/spec.md` in
   English, whatever the intent's language. Size it to the change: a
   reviewer reads it in a minute or two, so every line earns its place
   and a section with nothing new is dropped. Write plainly: short
   sentences, the words a colleague uses for the feature, no library
   internals or version numbers unless they are the risk. A small change
   fits in about 150 words outside code blocks. Headings are exactly these,
   in English and in this order, since `build` and reviewers find sections
   by them; only `## Solution` is required:

   ```md
   # Spec

   ## Problem        <!-- only what the grill added to the intent -->
   ## Solution       <!-- the chosen design and what it accepts -->
   ## Interface      <!-- what added or changed interfaces look like -->
   ## Tests          <!-- key scenarios, when not already in Solution -->
   ## Out of scope
   ## Open questions
   ```

   - **Problem** - a sentence or two the intent doesn't already say.
   - **Solution** - the chosen design in a short paragraph and the
     tradeoff it accepts. A rejected option gets one line with what ruled
     it out, only when a reviewer would ask about it. A module judged
     unfit to build on gets its prefactor here, as a design change, not a
     step. A decision that meets domain-modeling's ADR bar is a
     `### ADR: <title>` subsection in its ADR format; new or changed terms
     go in a `### Glossary` subsection in its glossary format.
   - **Interface** - a `diff` of the signatures, props and types the
     change adds or alters, each labelled with its file: what callers see,
     never function bodies or handler logic. Only when the change
     adds a module or moves a boundary: the owning module, its concern,
     its allowed importers and the interfaces tests go through, from
     `software-design`'s Planning step 4.
   - **Tests** - the scenarios that matter most as a situation → what a
     caller sees table, main path first, then the edge cases the
     interface pins. Behaviour, not test names or code. A small change
     puts the table in `## Solution` and drops this section. `build` adds
     whatever else the implementation needs.
   - **Visuals** - call the Skill tool for `show-me` and use its smallest
     fitting shape only where it reads faster than prose. Trees, `diff`
     blocks and tables go in as they are; Mermaid is published as an
     image per step 4.

   Open the draft in the `show-me` preview. Iterate on feedback,
   re-running the preview, until the user says to publish.

4. **Publish** - write the spec below the intent. Everything above
   `# Spec` stays as it is:
   1. Render each Mermaid block to PNG:
      `npx -y @mermaid-js/mermaid-cli -i <name>.mmd -o .scratch/<KEY>/<name>.png`.
   2. Upload each PNG with `uploadAttachmentToJiraIssue`, following the
      steps its result gives, and keep the id it returns for inline
      embedding. An attachment from an earlier publish with the same file
      name is replaced, not duplicated.
   3. Convert the spec to HTML per `getContentFormatGuide` for
      `editJiraIssue`. Each Mermaid block becomes its image, followed by
      an expand titled `Diagram source` holding the Mermaid source, so
      agents read the source.
   4. Read the description with `getJiraIssue`
      (`responseContentFormat: html`). Keep everything before the first
      `# Spec` heading (all of it when there is none), then a horizontal
      rule, then the spec; with an earlier spec, the old rule and spec
      are dropped. Write it back with `editJiraIssue`
      (`contentFormat: html`), read it again, and check the intent's words
      and headings are still there (Jira may reformat markup) and every
      section and image of the spec is present exactly once.

5. **Hand off** - the intent's link. The next step is `/build <KEY>`.

## Re-spec

When `build` stopped, read its report first; it says what broke. Run the
steps again, grilling only the decisions it reopens, and publish; `build`
re-plans the unshipped work.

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
