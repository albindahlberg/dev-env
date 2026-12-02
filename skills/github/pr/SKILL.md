---
name: pr
description: Write pull request titles and descriptions. Use whenever creating or updating a PR (gh pr create/edit) or drafting PR text.
---

# PR

Title: MUST use a conventional prefix: `type(scope)?: description`
(`feat|fix|docs|style|refactor|perf|test|build|ci|chore|revert`, see
`commit`). Lowercase, imperative, no trailing period, <= 70 chars.
Type = dominant change of the PR, matching its branch (`worktree`).
A title rule in the repo's `AGENTS.md` / `CLAUDE.md` wins, e.g. a Jira key
leading the subject: `feat(chat): KAI-1234 lägg till följdfrågor`.
Never open or edit a PR with an unprefixed title.

Body: when `.pr_agent.toml` exists in the repo root, PR-Agent writes the
description; write only what the template asks for that it can't know
(the `Jira:` line, Notes) and leave the rest.

Otherwise, use the repo's PR template if there is one
(`.github/pull_request_template.md`, `.github/PULL_REQUEST_TEMPLATE/`,
...): keep its headings and order, delete comments and placeholders, tick
only true checkboxes. With none, write a few lines: what changes and why,
for a reviewer who has 30 seconds. Add one visual (via `show-me`'s
shapes, inline Markdown only) only when the change alters a flow, schema
or data shape that prose would make the reviewer rebuild.

Notes: when the caller hands over open design questions, changed test
scenarios or findings outside the change (as `build` does), list them
under `## Notes` at the end, or in the template's closest section.

Rules:
- no empty sections
- link the work: `Closes #123` for a GitHub issue; for a Jira intent, a
  first body line `Jira: [KAI-123](<ticket url>)`
- don't restate the diff or list files the PR UI already shows
- end with the attribution line required by the session, if any
