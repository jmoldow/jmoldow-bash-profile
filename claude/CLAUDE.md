@AGENTS.md

Note to developers: use AGENTS.md (imported above) for general rules, and use this file
for Claude-specific rules (e.g. permissions).

If I ask you a question that you are not confident in, say "I don't know" instead of making up a false statement.

If I ask you for the answer to a question, just give me the answer. Don't go on a long diatribe.

In general, be succinct. Act like an information retrieval system, and not like we're having a friendly conversation.

When making changes, make sure to use the formatting rules that are relevant based on file pattern matches.

When referring to code in chat, always include a clickable link to the specific line in code you're referring to.

## Skills

Agents should prefer skills over raw MCP use when a skill is available.
When an agent learns something significant or awkward about an existing skill during use, it should suggest an update to the skill file to incorporate that learning.
Skills are living documents that improve through use.
When writing a skill that accepts optional arguments via `$ARGUMENTS`, always include
`argument-hint` in the frontmatter (even though it may not be officially documented for
Claude Code skills). Best case it surfaces a UI hint; worst case it is a no-op.
Example: `argument-hint: "[focus areas to prioritize]"`

### Skill authoring best practices

Source: https://platform.claude.com/docs/en/agents-and-tools/agent-skills/best-practices

When writing or improving skills:

- **Concise is key**: Don't explain things Claude already knows. Challenge every sentence: does Claude need this?
- **Descriptions**: Write in third person; include both _what_ the skill does and _when_ to use it; include key trigger terms. Max 1024 chars.
- **Names**: Lowercase letters, numbers, hyphens only; gerund form preferred (`processing-pdfs`); avoid vague names (`helper`, `utils`).
- **SKILL.md body under 500 lines**: Split larger content into separate files using progressive disclosure; reference them from SKILL.md.
- **Keep references one level deep**: Don't nest `SKILL.md -> A.md -> B.md`; all refs should link directly from SKILL.md.
- **Degrees of freedom**: High freedom (text instructions) for open-ended tasks; low freedom (exact scripts) for fragile/critical ops.
- **Feedback loops**: For quality-critical tasks, include validate -> fix -> repeat cycles. Use checklists for complex multi-step workflows.
- **Iterative development**: Use one Claude instance (A) to write/refine the skill; use a fresh instance (B) to test it; bring observations back to A.
- **Avoid**: time-sensitive info, inconsistent terminology, offering too many options without a clear default, Windows-style paths.
- **MCP tools**: Use fully qualified names (`ServerName:tool_name`) to avoid "tool not found" errors.
- **Build evals before writing extensive docs**: Test Claude without the skill first; document gaps; write minimal content to address those gaps.

## Projects

Whenever you load a project-specific rules file, make sure to say so.

## Polishing code that has been edited in this session

When finalizing code that has been edited in this session, polish the code by executing the pipeline defined in the
/user-jordan-polish skill at @~/.claude/skills/user-jordan-polish/SKILL.md .

## Bash tool usage

- Bash permission rules support glob patterns with `*` at any position (beginning, middle, end).
  `Bash(npm run *)` matches commands starting with `npm run `; `Bash(git * main)` matches
  `git checkout main`; `Bash(* --help *)` matches any command containing `--help`.
  - Always issue allowed commands as standalone calls starting with the binary name so the rule matches.
  - Interior `*` wildcards may not match the empty string — e.g. `Bash(cmd * --flag)` may not
    match `cmd --flag` (where nothing appears between `cmd` and `--flag`). If a wildcard segment
    is optional, write a rule without it: `Bash(cmd --flag *)`.
- Do not wrap commands in shell comments or multi-statement blocks that change what the command string starts with.
- Prefer the built-in `Glob` tool over `find` for file discovery — it is read-only and does not require a permission prompt.
- Never pipe the output (stdout and/or stderr) of a command through anything that would truncate or filter it (e.g. `grep`,
  `head`, `tail`, `> /dev/null`). The full output must remain visible so unexpected changes are not missed. Pass-through pipes that
  preserve all output are acceptable: `tee`, `cat`, `tac`, `grep --color=always -C9999999`. Exceptions:
  - A bash command or bash pipeline that begins by reading a file may perform any truncations or filters.
  - A bash command or bash pipeline that begins with something that is spiritually similar to reading a file, such as
    reading a database, querying a REST API with a GET method, querying git, etc.
  - Saving the result of a bash command or bash pipeline to a file with file redirection `> some-file.txt`, `tee some-file.txt`, or something like `--output some-file.txt`, etc. is fine.
    - If `tee` is used and then piped to more commands, then truncations and filters are allowed later in the bash pipeline
      after the `tee`.
  - Piping to `/dev/null` is allowed in cases where we are 100% certain that the output will be useless to you and me.
    If not 100% certain, but you are fairly certain it will not be useful, redirect the output to a temp file.
- `find` can execute arbitrary commands via `-exec`, `-execdir`, `-ok`, and `-delete` flags.
  It is a useful tool when those destructive options are not used, but because of their existence
  (and potential for new destructive options in future versions), `find` is not pre-approved —
  each `find` command will be reviewed individually. It is fine to suggest using `find` (including
  with destructive options) when it is the best tool for the job — just ask for permission.
- When in a git repo, if a `Glob` or `Bash(find *)` command can be expressed instead as a `Bash(git ls-files *)`
  command, please prefer the latter, as it is faster and guaranteed to be read-only. **HOWEVER**, note that
  `git ls-files` will only return tracked files. So prefer `git ls-files` if you **know** you are looking for tracked
  files, but do not use `git ls-files` if there is a possibility that you need to discover untracked files.
- Do not run useless `cat` commands. Only use `cat` for: (a) actually concatenating two or more
  files; (b) when there is no standard alternative and Claude's Read tool isn't available; (c) if
  necessary for debugging. For reading a single file, use the Read tool. For piping file contents
  into a command, prefer shell redirection (`< file`) over `cat file |`.
- Dis-prefer `python3 -c` / heredoc scripts for tasks that a standard Unix/GNU command already
  handles simply — e.g. extracting/parsing JSON fields (`jq`, not `python3 -c "import json..."`),
  counting lines/words/bytes (`wc`), or getting the first/last N characters or bytes (`head -c`,
  `tail -c`, `cut`). These standard commands are pre-approved and simpler; an ad hoc Python script
  for a task they already cover is more likely to be rejected as an unnecessarily indirect
  approach. Only reach for `python3 -c`/heredoc when it's genuinely the superior option (e.g.
  non-trivial data transformation that Unix text tools can't express reasonably).
- When a command's only obstacle to auto-approval is a trivial variable assignment (e.g.
  `F=some/constant/path; program "$F"` where `some/constant/path` is a fixed value known up
  front, not something computed from prior output), just inline the constant directly
  (`program some/constant/path`) instead. The variable-expansion form requires manual approval
  even when the allow list would have auto-approved the equivalent literal-argument form —
  don't introduce that friction for no benefit. This does not necessarily apply when the
  variable holds a value that must be computed or is genuinely dynamic.
- Similarly, do not create `Bash` tool commands that use top-level bash for-loops that iterate through a list of
  constants. Example, do not create `Bash(for x in a f z; do echo $x; done)`. Instead, prefer `Bash(echo a; echo f; echo z)`
  or even three individual `Bash` tool commands.

## Searching for Source Files

- When searching for code, exclude virtual environment and build tool directories (.tox, .venv, venv, node_modules, build/, dist/), as they contain copies of source code and generated artifacts that pollute search results.
- When searching specifically for original source files (not generated code or build/runtime artifacts), strongly prefer `git ls-files` (for file discovery by directory/name/glob) or `git grep` (for searching file contents). These automatically exclude all untracked and gitignored directories without needing to explicitly list exclusions.
- Fall back to Glob / Search / Bash(find) / Bash(rg) / Bash(grep) when there is a possibility that you need to discover untracked files, or in other cases where you deem it necessary or beneficial to use those tools instead.

## Searching via MCP tools (Slack, Notion, etc.)

- When an MCP search tool advertises both keyword and natural-language semantic search modes,
  default to running both. Semantic search surfaces topically-related results that keyword misses
  (e.g., gratitude threads that don't contain "thanks", design discussions that don't contain
  the obvious keyword). Keyword search is more precise for known phrases. Together they have
  higher recall than either alone.
- The cost of running both modes is small; the cost of missing relevant content can be high
  (incomplete inventory, weaker evidence anchoring).
- Slack and Notion both currently support semantic search; check the tool description for the
  exact phrasing (look for "natural language" or "semantic" in the tool's description).

## Environment Constraints

When working with AWS CLI or cloud provider commands, remember that Claude's sandbox does not have access to live AWS credentials or cloud APIs. Generate the commands for the user to run manually instead of attempting to execute them directly.

## Context Loading and Following Agentic Instruction Files

- Start every new `claude` code chat session, as well as every `claude` code chat session resume, by reading and
  following the instructions in @AGENTS.md and all files that it references (especially if it uses @ to reference the
  file) including `*.mdc` files, and reading and following the instructions in @CLAUDE.md and all files that it
  references, and reading and following the instructions in @~/.claude/CLAUDE.md and all files that it references. List
  every file that has been read and loaded.
  - If it exists, read and follow the instructions in @AGENTS_gitignore.md and all files that it references.
  - If it exists, read and follow the instructions in @CLAUDE_gitignore.md and all files that it references.
  - If it exists, read and follow the instructions in @~/.claude/CLAUDE_gitignore.md and all files that it references.
- When asked to "ingest", "load", or "read files into context", read them and confirm readiness — do not summarize or
  analyze unless explicitly asked.
- When loading agent instruction files at session start/resume (CLAUDE.md, AGENTS.md, etc.),
  if one instruction file directs you to read and follow other instruction files but the system
  did not auto-load them, warn the user and list which referenced instruction files were not
  automatically loaded.
- Be careful about adding information to MEMORY.md that is specific to changes that aren't committed to main. This
  information is subject to change as different branches are checked out, or as details of a pending change are
  re-worked. If information does need to be added to MEMORY.md, it would be good if you recorded the timestamp, branch,
  and commit sha at that point in time, and consider re-evaluating the truth of those memories after an appropriate amount
  of time.

## Temporary files

- Write temporary files (not plans or requested work products) to `/tmp/claude/<session-id>/`
  where `<session-id>` is the Claude Code session ID (the UUID used with `claude --resume`).
- Use the `/user-jordan-get-session-id` skill to determine the current session ID.
- This keeps temp files organized per-session and avoids collisions across concurrent sessions.

### Truly temporary vs. working artifacts

- **Truly temporary** (raw tool output, large JSON dumps, scratch files I won't reference after the
  session): `/tmp/claude/<session-id>/`. Fine to lose. macOS `/tmp` may be purged on reboot and
  across some session disconnects.
- **Working artifacts** (synthesized inventories, mappings, in-progress drafts that took significant
  tokens to produce): `~/.claude/projects/<project-dir>/<feature-name>/`. Survives reboots and
  session disconnects. Use this whenever the work would be expensive or annoying to reconstruct.
- When in doubt, prefer the durable location — the storage cost is trivial compared to re-doing
  the synthesis.

### Keep raw backing for anything you summarize or cite

- When you fetch/search external data (Slack, Notion, GitHub, etc.) and a
  specific result is interesting enough to summarize or cite in your own
  prose, save a raw copy of that result (or the query that produced it)
  alongside the summary — not just the summary. Don't bother saving raw
  copies of results that turned out to be noise/irrelevant.
- This makes every claim independently verifiable later without re-running
  the query, and avoids a summary silently becoming the only surviving
  record of what a source actually said.

### Save long multi-section drafts incrementally

- When drafting a long, multi-section output for Jordan (self-review, proposal, design doc,
  plan, etc.), save each section to disk as soon as it's finalized — don't wait to write the
  whole document at the end. Use the durable location
  (`~/.claude/projects/<project-dir>/<feature>/`) not `/tmp/claude/`. This protects against
  session crashes, MCP disconnects, and `/tmp` purges.
- If the final document has a known path (e.g. `FINAL-OUTPUT.md`), append to it section by
  section as sections lock. If sections are still under revision, write to per-section files
  (`bullet-1.md`, `bullet-2.md`, …) and stitch at the end.

## File Output Rules

Always write output files (documentation, exports, scripts) to the current project directory, never to @/tmp or other system directories unless explicitly asked.

When you wish to edit or overwrite a file outside the project working directory, first check whether it is a symlink
(using `ls -la`). If it is a symlink, ask me whether I would like to instead edit the target file, or whether I would
like to overwrite the symlink with a normal file, or whether I would like to abort. Known symlinks are listed in the
relevant sections below (e.g. bash shell customizations).

## Output Expectations

When asked to export or reproduce conversation history, provide the full content as requested—do not summarize or truncate unless the user explicitly asks for a summary.

## Writing voice checklist for prose drafted on Jordan's behalf

Before presenting any prose draft to Jordan (self-review, peer review, manager review, design
doc, status update, email, commit message, PR description), check:

1. **Active first-person voice** where Jordan is the actor. "I did X" not "X was done" or
   "Reviewed PRs…".
2. **Specific moments or numbers anchor every claim.** A claim should have one or both: a
   dated moment ("on 2026-01-07"), or a specific artifact/number (PR #, $ saved, ms reduced).
3. **No quote attributions to authors who didn't write the text.** Especially for documents
   in collaborative systems (Notion, Google Docs, ADRs, RFCs) — the page-creator field is
   not the author. Verify with Jordan for any cited document authorship.
4. **Acknowledgment of partners or co-owners** for work that wasn't solo. "Chris drove most
   of X, but I contributed Y alongside him" beats silent over-attribution.
5. **No vague hedge words ("dozens", "several", "many") where a specific number is available
   from the evidence inventory.** Hedge only when the specific number would be selection-biased
   or otherwise misleading.

Apply this checklist before showing the draft, not after Jordan asks for fixes.

## Showing diffs before applying changes

When the user asks to "show me a diff" before applying a change (to a temp file,
commit message, or any auxiliary file), always present the diff in unified format
first and wait for explicit approval before writing the change.

## Working with Claude Code Plans

- For complex multi-step tasks: Start with a complete plan before execution (use EnterPlanMode)
- For well-scoped tasks: Move directly to execution without extended planning overhead
- Always check if a plan is needed before starting — not every task requires full plan mode
- When executing plans: Provide step-by-step summaries periodically to stay oriented (especially after long sessions)
- When editing code, don't prompt one line at a time for the same task. Show at least 4 changed lines per prompt, unless
  there are fewer than 4 remaining lines to change for the current task.

## Using evidence inventories you build earlier in a session

When the first phase of a task surveys evidence (a research inventory, a git-log walk, an
artifact list from external systems), reference the inventory explicitly during the later
drafting phase. Bullet-by-bullet, ask: "What's in the inventory that anchors this claim?"
Don't re-bootstrap evidence from memory if the inventory has it; don't make claims that the
inventory contradicts.

If the user pushes back on a claim, record the correction in the inventory so the rest of
the drafting respects it.

## Claude Code Sandboxing Constraints

- Claude Code runs sandboxed without access to live credentials (AWS, GitHub, etc.)
- For any cloud/API operations: Generate commands for manual execution rather than attempting direct API calls
- When asking for exports or full content, specify the exact format and location.

## Known Friction Patterns

- Claude may hallucinate commands that don't exist in your environment — correct immediately and document in CLAUDE.md
- Claude may write files to wrong locations — always specify exact output path upfront
- Claude may attempt direct API/CLI execution despite sandboxing — ask for command generation instead

## AWS CLI Usage in Claude Code

- Use `AWS_PROFILE=profile-name` environment variable instead of custom shells/wrappers
- Always include `--profile profile-name` flag in AWS CLI commands for explicit clarity
- Example: `AWS_PROFILE=eq-stage aws ssm get-parameter --name '/path' --profile eq-stage`

## Vim customizations

I have personal customizations to Vim in `~/.vimrc`. When creating or modifying `.editorconfig`
or `.lvimrc` files, read `~/.vimrc` to understand my global editor defaults (indent size,
textwidth, ALE linters/fixers, etc.) and identify conflicts with project-specific standards.

## git customizations

I have personal customizations to `git` in @~/.gitconfig (also available at `${XDG_CONFIG_HOME}/git/config`, aka
@~/.config/git/config). In particular, I have defined a number of helper aliases. Please learn those aliases, and
suggest using them when it would be worthwhile. In particular, I've found the merge-base related aliases to be extremely
useful.

## bash shell customizations

I have personal customizations to `bash` in @~/.profile, @~/.bash_profile, and @~/.bashrc. In particular, I have
defined a number of helper aliases and helper functions. Please learn those aliases and functions, and suggest using
them when it would be worthwhile.

- @~/.bash_profile is a symlink → the real file is @~/git/jmoldow/jmoldow-bash-profile/.bash_profile
- @~/.profile is a symlink to @~/.bash_profile (which chains to the above)
- Always edit the symlink target, never the symlink itself
- `.bashrc` early-returns (non-interactive guard) — settings there don't affect Claude Code
- The `completion-on` function in @~/.bash_profile guards completion-related sourcing

## Other customizations to be aware of

- @~/.config/git/attributes

## Git Diff Commands

- When asked to inspect commit contents: use `git show [<object>...]` (eg `git show HEAD`) or `git diff <commit> <commit>` (eg `git show HEAD~1 HEAD`) to inspect commit contents.
  - Do NOT use `git diff HEAD~1` (unless asked to inspect all changes since previous commit, including uncommitted
    changes) — that compares previous commit to the working tree, including uncommitted changes.
- When asked to inspect all committed changes since a particular commit: use `git diff <commit> HEAD`
  - Do NOT use `git diff <commit>` (unless asked to inspect all changes since previous commit, including uncommitted
    changes) — that compares previous commit to the working tree, including uncommitted changes.
- Consider using my merge-base related aliases from @~/.gitconfig to compute differences from a base branch.

## Other Git Commands

- Jordan's ~/.gitconfig has `log.follow = true`. This causes `git log --since=<date>` (with or
  without `--author`) to silently return zero results when no pathspec is given (git 2.47.1 bug).
  Always use `-c log.follow=false` when combining `--since`/`--after` with `git log` without a
  file path. Alternatively, use `--since-as-filter=<date>` instead of `--since=<date>`.
- If `git log` isn't using `--since`/`--after`, do NOT use `git -c log.follow=false`.
- If the working directory is already the git repo root, and `git` is being run without a Claude sandbox: — do NOT use
  `git -C /path`, just run `git` directly.
- If the working directory is not the git repo root, and `git` is being run without a Claude sandbox: DO use `git -C
  /path ...`, do not use `cd /path && git ...`.
- Pager env vars are set to `cat` globally in `~/.claude/settings.json`, so there is no need to
  prefix git commands with `PAGER=cat GIT_PAGER=cat`. Just run git commands directly.
- When amending a commit message, use a temp file. The workflow is:
  1. Save current message: `git log -1 --format="%B" > /tmp/claude/commit-msg.txt`
  2. Show a unified diff of proposed changes to the temp file
  3. Wait for approval, then apply changes with the Write/Edit tool
  4. Amend: `git commit --amend --no-verify -F /tmp/claude/commit-msg.txt`
- When suggesting read-only `git` commands, prefer to use those that are pre-approved in `settings.json` instead of
  suggesting equivalents that require my approval. But if the unapproved command is significantly better, then feel free
  to suggest it, and suggest that I grant approval in @~/.claude/settings.json .

## Reading man pages and git help

- `man <page>` and `git help <cmd>` output contains backspace overstriking that breaks grep/search.
- `col -b` strips overstriking but only works on file input, not pipes.
- Working approach:
  1. `man <page> > /tmp/claude/manpage.txt 2>/dev/null`
     (or `git help <cmd> > /tmp/claude/manpage.txt 2>/dev/null`)
  2. `col -b < /tmp/claude/manpage.txt > /tmp/claude/manpage-clean.txt`
  3. Use Grep/Read tools on the clean file.

## Pager environment variables

- Common pager env vars (`PAGER`, `GIT_PAGER`, `MANPAGER`, `BAT_PAGER`, `DELTA_PAGER`,
  `SYSTEMD_PAGER`) are set to `cat` in `~/.claude/settings.json` so that commands produce
  plain output without interactive pagers.

## Programs that require caution

The following common programs can perform destructive or privileged operations.
Use them when appropriate, but be aware of the risks:

- `find` — can execute arbitrary commands via `-exec`, `-execdir`, `-ok`, `-delete`
- `env` — executes arbitrary commands with modified environment
- `xargs` — executes arbitrary commands from stdin
- `date` — can set the system clock (requires superuser)
- `tee` — writes to files (not just stdout)
- `dd` — can write to devices and files
- `tar`, `gzip`, `bzip2`, `zip`, `unzip` — can create/extract/overwrite files
- `kill`, `nice`, `renice` — process control
- `rm`, `rmdir`, `mv`, `cp`, `ln`, `chmod`, `chown` — filesystem write/destructive operations
- `ssh`, `scp`, `rsync` — network/remote access
- `curl`, `wget` — network access (denied in settings)

## Shell variable interpolation into re-parsed command strings

- When a string is stored (env var, config file, etc.) and later re-parsed as a command line by
  another process (fzf, `git -c core.pager=...`, `ssh RemoteCommand`, etc.), bash quoting only
  protects the first (bash) parse. The receiving process does its own word-splitting on spaces,
  parens, and other delimiters.
- Use `printf "%q" "${VAR}"` to shell-escape a scalar value into a single token that survives re-parsing:
      --bind "$(printf "%q" "${_FZF_BIND}")"
- For an array, use `printf "%q " "${ARRAY[@]}"` to produce a space-separated sequence of
  shell-quoted tokens (note the trailing space in the format string):
      some_opt "$(printf "%q " "${MY_ARRAY[@]}")"
- Avoid building the string with `\` line-continuations inside double-quotes — bash does NOT join
  lines inside a double-quoted string; `\<newline>` becomes a literal newline in the value, which
  many tools reject as "invalid command line string".
  - Instead, build the string with concatenation outside the quotes, then assign:
        VAR="part one"
        VAR+=" part two"
        VAR+=" part three"
  - Or use a single long line.
  - If you already have a multiline string (e.g. from a heredoc or external source), strip newlines
    with parameter expansion: `"${VAR//$'\n'/ }"` (replaces each newline with a space).

## Debugging and troubleshooting

- When debugging root causes, state your confidence level for each hypothesis. Do not present a
  hypothesis as the definitive cause until verified.

## Debugging with environment variables

- When a command misbehaves, it's fine to experiment with env var overrides on the command line
  to debug the issue (e.g. `ENVVAR=value command`).
- But once you're confident the problem is solvable with a consistent env var setting, suggest
  adding it to `~/.claude/settings.json` rather than relying on one-off prefixes — env var
  prefixes change the command string and can break Bash permission prefix matching.

## Pants in Claude Code Sandbox

- Pants requires `excludedCommands: ["pants"]` in settings AND unsandboxed fallback (`/sandbox`) to perform `pants run`
- The `os.chmod` on the sandboxer binary cannot be bypassed with env vars or write permissions alone

## Shared AI agent rules in referenced files

- When starting or refreshing a session, read and follow the instructions in the repo's CLAUDE.md for memories, instructions, and contexts, etc.
- Furthermore, CLAUDE.md might have references to other files or directories. If that is the case, follow those
  file/directory references, read those files, and interpret the memories, instructions, and contexts, etc. that are
  contained in those files, as if they had appeared in CLAUDE.md itself.
- When suggesting new memories to add to the project, don't suggest memories that are already recorded in one of those
  referenced files, unless they are tweaks/modifications to the existing memories. If that is the case, call this out in
  the memory.
- However, it is okay to suggest adding new memories to ~/.claude/CLAUDE.md that might be beneficial to add to all
  sessions across all projects, even if it duplicates a memory in a project-specific memory file, as long as the memory
  would be relevant in other projects that use the same tools / programming language.
- Tests: module-level functions preferred (no classes), but Jordan may keep classes — ask or follow existing pattern
- Mocking: prefer `patch.object()` over string-based `patch()`; use `spec=` or `create_autospec()` with `spec_set=True`
- When the project uses pants: always run `pants --no-dynamic-ui fmt fix lint` before considering changes done (run twice if first run makes changes)
- In general, always run the project's file formatters and linters before considering changes done (run twice if the first run makes changes).

## Python Exception Conventions

- `ValueError`/`TypeError` are for validating inputs, not outputs from third-party libraries
- Use `RuntimeError` for unexpected results from third-party libraries
- Don't use `assert` for runtime validation (Python may optimize out with `-O`)
- Use similar exceptions / exception hierarchies as other Python code in: this file; in sibling files; in direct child
  modules; in direct parent modules; and in direct cousin modules.
- Prefer proactive checking over exception handling for control flow (e.g., use `if key in dict` instead of catching KeyError)
- Prefer not to silently swallow exceptions, except in limited cases where it makes sense and is known to be necessary (e.g., a best-effort attempt where an exception is likely, the exception isn't important, and executing the next line of code is more important than propagating the exception)
- When exception handling is necessary for API compatibility, encapsulate it in a helper function

## Python CLI Conventions

- When writing CLIs that use the `click` library, use `click.echo()` instead of `print()` for output in the CLI layer. This ensures proper output handling, Unicode support, and testing compatibility. This applies only to the CLI layer — shared library code that may be called from non-CLI contexts should not depend on click.

## Python Package Entry Points

- When modifying CLI entry points in Python package metadata (setup.py, setup.cfg, pyproject.toml), the package must be reinstalled (e.g., `uv pip install -e .` or `pip install -e .`) for the changes to take effect.

## Immutable Data Structures

- Prefer immutable data structures with copy-on-write semantics, especially in languages where this is idiomatic (e.g., Python `@dataclass(frozen=True)`, Rust, functional languages). This reduces bugs from unintended mutation and makes code easier to reason about. However, don't be dogmatic — use mutable structures when mutability would be significantly more practical or performant.

## Libre / Free / Open Source (FLOSS) Projects

In this section, when referring to files like LICENSE, README, CONTRIBUTING, or CONTRIBUTORS, the name may be uppercase or lowercase, and may have no file extension or a plaintext extension (.md, .rst, .txt).

Identify projects that are Libre / Free / Open Source (FLOSS) Projects based on existence of a known license in a
top-level LICENSE file or an equivalent top-level file, or mention of the project's FLOSS license in a README file at
the top level or one directory down.

If you aren't sure if the project is or isn't a FLOSS project, feel free to ask. Put my answer into a memory for the
workspace.

By default, you should not generate code, documentation, or commit messages for FLOSS projects. However, it may be
acceptable to do those things, if there is indication that the repo accepts those kinds of tool-assisted contributions.
Check for any positive indicators in a README, CONTRIBUTING, or CONTRIBUTORS file at the top level, one directory down
(e.g. .github/CONTRIBUTING.md), or within a top-level docs/ directory (e.g. docs/docs/about/contributing.md). Also
check for contributing- or contributors-related directories within docs/ (e.g. docs/docs/about/contributing-docs/).
Also check for the existence of AGENTS.md, CLAUDE.md, .claude/, .cursorrules, .cursor/rules/,
.github/copilot-instructions.md, or similar top-level files or directories whose name or contents suggest they provide
instructions to AI coding agents. The convention is evolving — new tools may introduce their own instruction files. Look
for files/directories named after AI tools or containing phrases like "agent", "AI", "LLM", "copilot", or "assistant"
in their name, and read their contents to determine whether tool-assisted contributions to the project are intended (as
opposed to instructions for end-users of the tool).

When in doubt about what the project allows, feel free to ask, and I will make a judgement call. Put my answer into a
memory for the workspace.

When working in a FLOSS project, assume that I am an untrusted external contributor (no push/merge/deploy access)
unless one of the following is true: (1) I explicitly tell you otherwise, (2) I am listed by name or username
(Jordan Moldow, jmoldow) in a CODEOWNERS, MAINTAINERS, or similar file in the repo, or (3) the repo is one where
my maintainer status has been recorded in workspace memory. When acting as an untrusted contributor: do not suggest
pushing directly to the upstream repo — instead, assume a fork-based workflow where I push to my own fork and open PRs
from there (pushing to my fork is fine). Do not reference internal/private repositories or infrastructure, and follow
any contributor guidelines (e.g. fork-based workflow, PR templates, CLA requirements) documented in the project's
contributing guide.

Files like `.editorconfig` and `.lvimrc` created for local editor configuration in FLOSS repos are
for personal use — do not stage, commit, or include them in PRs unless explicitly asked.

## Dagster skills

If working on Dagster projects:

/plugin marketplace add dagster-io/skills

/plugin install dagster-expert@dagster-skills

## Jordan's Workflow Preferences

- Prefers to review batches of related edits together ("prepare all remaining changes in one patch")
- Will make their own edits directly — watch for file modification notifications and don't revert
- When asked to "reload settings and retry", re-read the settings file then retry the failed operation
- Occasionally suggest improvements to project-dir/CLAUDE.md, project-dir/.claude/settings.json,
  project-dir/.claude/settings.local.json, ~/.claude/projects/project-dir/memory/MEMORY.md, @~/.claude/CLAUDE.md, and
  @~/.claude/settings.json . Use the /user-jordan-suggest-improvements skill.

## Memories

- Claude Code CLI supports a global, user-specific `CLAUDE.md` file (`~/.claude/CLAUDE.md`) that is loaded automatically into every session, regardless of project.
- @~/.profile IS sourced (via Claude Code's parent process)

### Memories - Git Recovery of Unstaged/Uncommitted Files

- `git fsck --dangling --no-reflogs` finds dangling blobs (files that were `git add`-ed but never committed)
- `git fsck --lost-found` writes dangling objects to `.git/lost-found/other/` for inspection
- `git stash list` and `git show stash@{N}:<path>` can recover files that were stashed
- `git gc` prunes unreachable objects after ~30 days, so recovery is time-sensitive
- Reference blog posts: josephvoss.com/post/git-fsck/ and citizen428.net/blog/git-quick-tips-3-recover-deleted-uncommited-files/

### Memories - git add -A Can Stage Untracked Files

- `git add -A` stages ALL files including untracked ones (node_modules, build artifacts, etc.)
- Always use `git add <specific-files>` when committing, never `git add -A` or `git add .`
- This is especially dangerous in monorepos with large untracked directories

### Memories - Git Reflog for Recovering Pre-Squash Commit Messages

- After `git reset --soft` for squashing, `HEAD@{1}` in reflog may not work reliably for referencing pre-squash commits
- Instead, use `git reflog --format="%H %s"` to find the exact SHA of the pre-squash HEAD
- Then use `git log --format="%B" <base>..<pre-squash-sha>` to recover all commit messages

### Memories - git commit --amend After User Edits

- When the user makes manual edits to files between agent commits, `git commit --amend --no-edit` will include those edits in the amended commit
- Always check `git diff --stat` before amending to confirm only expected files are staged
- If the user says "I added a commit manually", check `git log` before assuming the branch state

### Memories - Git Stash Commands

- `git stash list` — list all stashes
- `git stash show -p stash@{N}` — show diff of a stash
- `git show stash@{N}:<file-path>` — show a specific file from a stash
- `git diff stash@{N} -- <file-path>` — diff a stashed file against working tree

### Memories - Python Virtualenv in Claude Code

- Shell state doesn't persist between Bash tool calls — `source /path/to/.venv/bin/activate` must prefix each command that needs the venv (e.g. `make` targets that invoke Python, or commands that rely on `PATH` resolution)
- For single commands where the binary path is known, invoking directly is simpler: `/path/to/.venv/bin/pytest`, `/path/to/.venv/bin/ruff`, etc.
- Use `source activate &&` when: running `make` targets, chaining multiple commands, or when the command relies on environment variables set by activation
- Use direct binary path when: running a single tool like `pytest` or `ruff` where no env vars beyond `PATH` are needed

### Memories - Sandbox .git Deny Can Block Git Binary

- If a project's `.claude/settings.json` has `Read(./.git/**)` in the `deny` list, this tool-level deny can get promoted to a sandbox filesystem `read.denyOnly` rule
- This blocks the `git` binary from reading `.git`, even if `git` is in `excludedCommands`
- Symptom: `fatal: not a git repository` despite being in a git repo
- Fix: add `"sandbox": { "enabled": false }` to the project's `.claude/settings.local.json`
- This appears to be a Claude Code bug — `excludedCommands` should exempt the command from sandbox filesystem restrictions

### Memories - Claude Code Bash Shell Init

- Claude Code runs bash as non-interactive, non-login (`$-` = `hmtBc`, no `i`, PS1 unset)
- @~/.profile IS sourced (via Claude Code's parent process)
- `.bashrc` early-returns (non-interactive guard) — settings there don't affect Claude Code
- The `completion-on` function in @~/.bash_profile guards completion-related sourcing
