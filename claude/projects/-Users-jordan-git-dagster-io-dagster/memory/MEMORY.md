## FLOSS Status
- dagster-io/dagster is a FLOSS project (Apache License 2.0)
- Accepts tool-assisted contributions: Yes (CLAUDE.md with detailed agent instructions for development workflows)
- Contributor status: Untrusted external contributor (not a maintainer). Use fork-based workflow.

## Agent Instruction Files (as of 2026-03-17, master=5164e971b3f)
Note: This is a snapshot — the actual repo state is the authoritative source. New files/directories may appear.

### CLAUDE.md files (6)
- `CLAUDE.md` — main development guide (setup, commands, code quality, PR operations)
- `docs/CLAUDE.md` — docs-specific: Docusaurus setup, yarn commands, API doc builds
- `python_modules/automation/automation/dagster_dev/CLAUDE.md` — dagster-dev CLI command naming conventions
- `python_modules/libraries/dagster-dg-cli/dagster_dg_cli/api_layer/schemas/CLAUDE.md` — Pydantic BaseModel exception (not @record) for FastAPI compat
- `python_modules/libraries/dagster-dg-cli/dagster_dg_cli/cli/scaffold/branch/CLAUDE.md` — dg scaffold branch architecture guide (Claude SDK integration)
- `examples/docs_snippets/docs_snippets_tests/snippet_checks/guides/CLAUDE.md` — snippet test instructions (tox -e docs_snapshot_update)

### .claude/ directory
- `.claude/settings.json` — pre-approves read-only gh/gt/git commands, pytest, dagster-dev, erk; ERK hooks on UserPromptSubmit and ExitPlanMode
- `.claude/agents/` — 4 agents: agent-coach (perf analysis), buildkite-expert (CI diagnosis), code-standards-enforcer (coding conventions audit), pr-update-expert (AI-assisted PR workflow)
- `.claude/commands/` — 10 slash commands + ERK subdirectory (17 erk workflow commands)

### Other
- `.cursor/` at `examples/docs_snippets/docs_snippets_tests/snippet_checks/guides/.cursor/`

## Slash Commands: Contributor Relevance

### Useful for external contributors
- `/write_pr_summary` — generates PR description in project's standard format
- `/gh_issue_solve <number>` — analyzes GitHub issue and proposes implementation plan
- `/migrate-nt-to-record` — converts NamedTuple to @record (common refactoring task)
- `/validate_changed_docstrings` — catches RST docstring errors before CI

### Require internal tooling (less useful for external contributors)
- `/ai_update_pr` — uses dagster-dev CLI and Graphite (gt)
- `/enforce_standards` — uses gt squash/gt restack. Workaround: skip gt commands and run just the code-standards-enforcer agent directly.
- `/analyze_diamond_feedback` — requires Graphite Diamond integration
- `/diagnose_bk_failure` — requires Buildkite MCP server
- `/dg_troubleshoot_run` — requires dg CLI with API access

## Dagster Plugin
- dagster-expert skill available via: `/plugin marketplace add dagster-io/skills` then `/plugin install dagster-expert@dagster-skills`

## Dev Environment Setup
- Virtualenv at `.venv` — activate with `source .venv/bin/activate`
- Create with `uv venv --python <version>` then `make dev_install` (see `docs/docs/about/contributing.md` for the current Python version)
- Required for: `make ruff`, `pytest`, `make pyright`
- Bash commands in Claude Code need `source .venv/bin/activate && <cmd>` prefix since shell state doesn't persist between calls
- Preferred pattern: `source .venv/bin/activate && pytest ...` and `source .venv/bin/activate && make ruff` — both `pytest` and `make ruff` are pre-approved, and `source:*` is pre-approved in settings.local.json
- Avoid invoking via full path (`.venv/bin/pytest`, `.venv/bin/ruff`) — those paths are NOT in the allow list and will require manual approval

## Sandbox Issue: .git deny blocks git binary
- Project `.claude/settings.json` denies `Read(./.git/**)` (tool-level deny)
- This gets promoted to sandbox filesystem `read.denyOnly`, blocking the `git` binary
- `excludedCommands: ["git"]` in global settings does NOT override this
- Fix: `settings.local.json` with `"sandbox": { "enabled": false }`
- Likely a Claude Code bug — deny rules should not override excludedCommands

## dagster-docs check docstrings
- `dagster-docs check docstrings --changed` only checks uncommitted files (uses `git diff --name-only HEAD`)
- Does not accept file path arguments
- `--package dagster` checks all symbols in the package (slow, broad)
- Not useful for reviewing already-committed changes on a branch

### Workaround: validating docstrings for committed branch changes
1. Save branch versions of changed files to `/tmp/claude/<session-id>/`
2. `git checkout <merge-base-sha>` — detach HEAD to the merge-base (get SHA via `git merge-base-main-HEAD HEAD`)
3. Copy saved files back into the working tree (unstaged changes relative to the detached HEAD commit)
4. Run `dagster-docs check docstrings --changed`
5. Restore: `git checkout -- <only the specific files you copied>` to discard them, then `git checkout <branch-name>`
   - Use explicit file paths in step 5, not `-f`, to avoid blindly discarding unrelated working tree changes

## Key Internal Tools
- `dagster-dev` — internal CLI for build/review automation
- `gt` (Graphite) — PR stacking tool used heavily in maintainer workflow
- `erk` — workflow automation (hooks in .claude/settings.json)
- Buildkite MCP server — CI integration for buildkite-expert agent
