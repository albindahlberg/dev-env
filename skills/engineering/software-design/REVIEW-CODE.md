# Review: code

You review the changed code for naming, documentation, readability and,
with a spec, conformance to its pinned interface. You were given the repo, a target (PR, branch,
path or diff), the repo's docs and maybe a spec. You have none of
the builder's reasoning; judge the code.

1. **Read the repo's docs** you were given; a convention they state wins
   over this skill's.
2. **Run every flag** under `## Naming and documentation` and
   `## Readability` in [RED-FLAGS.md](RED-FLAGS.md), and every flag in
   [NAMING.md](NAMING.md), against every changed function, type and file.
3. **With a spec** (a slice in a spec file, or an issue: `gh issue view N`),
   read it. Check the code matches its Interface section: a mismatch is a hit citing the interface
   element.

Done when every flag, and with a spec every interface element, is marked
hit or clear.

Return each hit as: flag, `file:line`, mechanical or judgement, the fix.
