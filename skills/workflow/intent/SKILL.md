---
name: intent
description: 'Capture a problem as one or more intents: grill the originator on the problem space (no solutions), then file each single bug or behaviour as a loose intent in a Jira ticket that `spec` picks up. Use when the user has an idea, request, or problem to write up before any design, or a larger piece of work to break into intents. Trigger: "intent", "write an intent", "capture this idea", or /intent.'
---

# Intent

An **intent** describes a problem; a **spec** is a technical solution to
it. Output: intents, each filed as a Jira ticket's description, each one
bug or one behaviour, complete on its own, describing the problem loosely
enough that a colleague can pick it up. The solution belongs to `spec`,
which takes one intent at a time and appends its spec below it.

1. **Grill** - per [Grilling](#grilling), as an analyst, on the problem
   space only: what can't be done today, who hurts, what better looks
   like, constraints and what's out of scope. If an answer proposes a
   solution, record the need behind it and park the solution for `spec`.
   Look up facts (existing intents, code, docs) yourself; ask the user
   only for decisions and context they alone have.

   Work the tree breadth-first. When it shows more than one independent
   bug or behaviour, each becomes its own intent; settle the split with the
   user before drafting.

2. **Confirm** - draft each intent in the language the project's recent
   tickets use (Swedish in KAI), about 100 words, a 15-second read:

   ```md
   ## Problem
   ## Önskat utfall
   ## Begränsningar      <!-- incl. out of scope; drop if empty -->
   ## Öppna frågor       <!-- drop if empty -->
   ```

   Title: what the intent wants, as a short imperative naming the goal,
   not its mechanism: `Byt webbappen till Keycloak-klienten för
   produktion`. Show the drafts in the `show-me` preview and wait for an
   explicit yes.

3. **File** - the Jira project comes from the user, or `AGENTS.md` /
   `CLAUDE.md`. Search for duplicates first (`searchJiraIssuesUsingJql`,
   `text ~`). When a ticket already covers the same problem, show it and
   ask whether to append the intent to it, file a new one linked to it,
   or skip; recommend one, and never edit an existing ticket without a
   yes. Otherwise file each intent with the Atlassian MCP
   (`createJiraIssue`, markdown body), or `acli jira workitem create -p KEY
   -t Story -s "<title>" --description-file <file>` without the MCP.
   Issue type is the project's story type unless the user says bug or
   task. Several intents from one grill go under the epic the user names,
   if any.

4. **Hand off** - list the intents' links; the next step is
   `/spec KEY-123` per intent.

## Grilling

Call the Skill tool for `mattpocock-skills:grilling` (Codex: `grilling`)
and ask each round through the **AskUserQuestion** picker instead of a
text block:

- One frontier decision per `questions` entry; `header` a topic of at
  most 12 characters; the full question with its context.
- 2-4 mutually exclusive `options`, your recommendation first with
  "(Recommended)" in its label and the tradeoff in each `description`.
  Never add your own "Other".
- More than 4 questions in a round: several calls, still one round.
- A question that doesn't reduce to 2-4 concrete options is asked as
  plain text. No picker (Codex): numbered plain-text questions, each with
  a recommended answer.
