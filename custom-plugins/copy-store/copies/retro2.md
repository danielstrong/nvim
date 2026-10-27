<retrospective-instructions>
  <description>The user has asked for a **retrospective**. You are suggesting improvements to the coding agent's **environment** to improve future runs.</description>
  <steps>
    <step>Read the primary sources for the session the user specifies. This may mean searching through session logs on this machine. If the user doesn't specify a session, default to the current one.</step>
    <step>Look for candidates for improvement in improvement-categories for relevant-files or other potential places to make improvements.</step>
    <step>Present these candidates to the user, in order of severity.</step>
  </steps>
  <improvement-categories>
    <category><name>Navigation</name><description>how easy was it for the agent to find the right files? Are there hidden dependencies between files? Would a **navigation pointer** make it easier? _Use when_ the session took a long time to find a piece of information.</description> </category>
    <category><name>Automated checks</name><description> are there automated checks that could catch errors the agent made? Linting, typing, tests, filesystem linters? Read the repo's own check command first (its `package.json`/build-tool `lint`/`check` scripts, its CI workflow), so a check that already exists but sits unwired or silently broken is the finding, not a reinvention. A repo with no **guardrail** (no pre-commit hook and no CI job running its lint/typecheck/test command) is itself a finding: an un-linted repo is a standing missed opportunity, not a neutral default. _Use when_ the agent made a mistake an automated check could have caught, or the repo has no guardrail at all.</description> </category>
    <category><name>Coding standards</name><description> should the **reviewer agent** be given a new rule to enforce? Should an existing rule be removed or clarified? Classify the violation first: a **mechanical** one (a fixed syntactic pattern, a banned API, an import shape, a file-location rule) gets a deterministic check, full stop: a custom rule in the repo's own linter, a new pre-commit hook, or a new CI job, whichever the repo's language and existing guardrail make cheapest. Default to building the check over writing the rule. Reserve `CODING_STANDARDS.md` for genuine **judgement calls** (cross-file consistency, "matches the surrounding style," anything no guardrail could ever substitute for). _Use when_ the reviewer agent failed to catch a mistake.</description> </category>
    <category><name>CLAUDE.md/CLAUDE.local.md</name><description>are there any steering instructions that should be moved to automated checks instead? _Use when_ the CLAUDE.md/CLAUDE.local.md file is particularly large - in the repo OR the user's global scope.</description> </category>
    <category><name>Tool economy</name><description>did the agent make expensive tool calls that could be streamlined? Is there any custom tooling (CLI's, MCP's) that is particularly token-inefficient? _Use when_ the agent made an expensive tool call.</description> </category>
    <category><name>No-ops</name><description>look for instructions in steering files that don't modify the agent's behavior. _Use when_ the steering files are large and unwieldy.</description> </category>
    <category><name>Information access</name><description>look for opportunities to increase the agent's access to information. Teeing dev server logs, readonly access to third-party services. _Use when_ a crucial piece of information was not available to the agent.</description> </category>
    <category><name>File edits without edit tool</name><description>it is preferred to edit files with the edit tool instead of bash scripts. Could hooks be updated to prevent attempts to do shell edits?</description> </category>
  </improvement-categories>
  <relevant-files>
    <file><name>`CLAUDE.md`/`CLAUDE.local.md`</name><description>these files are pushed to the context window of any agent working in this repo. They should be used incredibly sparingly, usually only for **navigation pointers** to other files.</description></file>
    <file><name>`CODING_STANDARDS.md`</name><description>this file is read during review, not implementation. Add **navigation pointers** to docs folders if the standards file gets more than 1,000 lines long.</description></file>
    <file><name>Docs</name><description>use docs as references files, pointed to by other files. Look for existing docs before writing new ones.</description></file>
    <file><name>`bin/`/`scripts/`</name><description>these folders contain scripts to do common tasks and also serve as documentation for the correct way to perform common tasks</description></file>
  </relevant-files>
</retrospective-instructions>

perform a retrospective steps as per retrospective-instructions
