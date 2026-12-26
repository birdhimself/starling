<p align="center">
  <img src="docs/logo.svg" alt="Starling logo" width="200">
</p>

# Starling

My shared instructions, skills, scripts and checks for coding agents. Each
repository installs Starling as a committed `.starling/` folder, so the
rules are written once and every clone, CI run and agent session has them,
with nothing to set up on the machine.

Starling is built for my own repositories and assumes how I work: GitHub
or Forgejo, rebase merges, Conventional Commits and a lot of the work done
by agents.
It is public and MIT-licensed, so read it or borrow from it, but I do not
support other setups.

The reasons behind all of this are in [docs/design.md](docs/design.md).

## What a repository gets

- **Shared rules for agents:** `.starling/AGENTS.md`, pulled into the
  repository's `AGENTS.md` in a block updated by Starling.
- **Checked commit messages:** one script,
  `.starling/bin/check-commit-msg`, run by a commit-msg hook and by a CI
  workflow on ready pull requests and pushes to the default branch.
- **A guard against skipped checks:** hooks for Claude Code, Codex and
  Antigravity CLI, and a plugin for OpenCode, that stop agents from
  bypassing the git hooks.
- **[Skills](#skills)** for the work around issues, commits and pull
  requests, for Claude Code, Codex, OpenCode and Antigravity CLI.

Everything lives in the repository. Nothing is installed per user or per
machine: no global git hooks path, nothing on `PATH`, nothing in
`~/.claude` or `~/.codex`.

## Requirements

- git, POSIX `sh` and POSIX `awk`, for every script and hook.
- For the skills that work with issues and pull requests, in a repository
  on GitHub: `gh`, signed in. Joining pull requests into a stack also
  needs the `gh stack` extension.
- In a repository on Forgejo: `curl` and `jq`, and a token, in
  `FORGEJO_TOKEN` or as the password git's credential helper holds for the
  host. Forgejo has no issue types, sub-issues or stacks of its own, and
  its API cannot resolve a review thread: the skills say what they do
  instead.
- `jq`, only to merge Starling's settings into an existing
  `.claude/settings.json`, `.agents/hooks.json` or `.codex/hooks.json`.
  Without it, the installer says what to merge.

Forgejo support is experimental. It was tested against one Forgejo
version, command by command, and no agent has yet taken an issue to a
ready pull request there with the skills.

## Install

In the repository:

```sh
curl -fsSL https://raw.githubusercontent.com/birdhimself/starling/main/install | sh
```

That installs the newest release. For a given one, end the command with
`| sh -s -- vX.Y.Z`.

Nothing is committed. Review the changes and commit them; the installer
prints the header to use, `build: install Starling vX.Y.Z`.

Besides `.starling/`, the installer sets up:

| Path                                             | What                                                                            |
| ------------------------------------------------ | ------------------------------------------------------------------------------- |
| `AGENTS.md`                                      | A managed block with the shared rules. A lone `CLAUDE.md` is renamed to this. |
| `.claude/skills/<name>`, `.agents/skills/<name>` | A link to each of Starling's skills, for Claude Code and Codex.                 |
| `.github/workflows/starling-commits.yml`         | The CI check of every commit. On Forgejo, in `.forgejo/workflows/`.             |
| `.claude/settings.json`                          | The Claude Code hooks, and Claude Code's own commit and pull request lines off. |
| `.agents/hooks.json`                             | The same hooks for Antigravity CLI, as the hook set named `starling`.           |
| `.codex/hooks.json`                             | The Codex hooks. Review and trust them in `/hooks`.                           |
| `.opencode/plugins/starling/`                    | The OpenCode plugin, which activates the hooks and guards shell commands.       |
| `.prettierignore`                                | `.starling/` and the plugin, in a project that uses Prettier.                   |
| `core.hooksPath` in the clone's git config       | Points to `.starling/hooks`, unless another tool already set it.                |

If the project uses Renovate, the installer prints a rule to add to its
configuration, so that Renovate leaves Starling's files alone.

### In a repository that already has its own setup

The installer cannot judge what a repository already had: skills that one
of Starling's now replaces, rules in `AGENTS.md` that the shared rules
repeat or contradict, hooks that another tool ran. The `adopt-starling`
skill compares the two, proposes what to remove, what to keep and what to
move into [policy files](#adapting-a-project), and changes only what you
confirm. To install and adopt in one go, paste this into your agent:

```text
Install Starling in this repository:

curl -fsSL https://raw.githubusercontent.com/birdhimself/starling/main/install | sh

Then follow .starling/skills/adopt-starling/SKILL.md to fit the repository
to it. Show me the proposal before you change anything, and commit nothing.
```

The prompt names the file so that it works even when the agent has not
picked up the newly linked skills yet. Later, `/adopt-starling` does the
same, for instance after an update that brought a skill one of your own
overlaps.

## After cloning

`core.hooksPath` is local to a clone, so each clone activates the hooks
once:

```sh
.starling/bin/activate-hooks
```

Claude Code and Antigravity CLI do this at session start, and OpenCode's
plugin does it when it loads the project. Codex does it once you trust the
project and approve Starling's hooks in `/hooks`. A dev container's
`postCreateCommand` or a Node `prepare` script can also run it:

```sh
test ! -d .starling || sh .starling/bin/activate-hooks || true
```

When another tool such as husky has set `core.hooksPath`, activation leaves
it alone and prints the command that takes over once that tool is gone. CI
still checks every commit in the meantime.

## Update

```sh
.starling/bin/update          # the newest release
.starling/bin/update vX.Y.Z   # a given release
```

This replaces `.starling/` and refreshes the files in the table above. It
refuses to run with uncommitted changes to tracked files, so the diff shows
only Starling's changes, and it commits nothing. Commit the result as
`build: update Starling to vX.Y.Z`.

When switching back to a release that used the shared-rules import,
remove the managed block in `AGENTS.md` so that release uses its own rules.

Never edit files in `.starling/` or `.opencode/plugins/starling/`: the next
update overwrites them. Change them in this repository and release a new
version.

## Adapting a project

Keep project instructions outside the marked Starling block in `AGENTS.md`.
Starling refreshes the block from `.starling/AGENTS.md` on update.

| To                             | Use                                                                                     |
| ------------------------------ | --------------------------------------------------------------------------------------- |
| Allow commit scopes            | `.starling.conf`, below.                                                                |
| Name the forge                 | `.starling.conf`, below. Only where the origin remote does not say.                     |
| Choose the CI runner           | The Actions variable `STARLING_RUNNER`, below.                                          |
| Refine the shared rules        | The project's own `AGENTS.md`.                                                          |
| Add a git hook                 | `.githooks/<name>`, which Starling's hooks run after their own checks.                  |
| Adapt one of Starling's skills | `.agents/policy/<skill>.md`, which that skill reads.                                    |
| Add a skill of its own         | `.agents/skills/<name>/`, linked from `.claude/skills/<name>`. `write-skill` does this. |

The names of Starling's skills are reserved. When a project already has an
entry with one of those names, the installer leaves it alone and says so,
and `adopt-starling` proposes whether to replace or rename it.

`.starling.conf` is in git's config format:

```ini
[commit]
	scopes = client server deps
```

Without `scopes`, commit headers take no scope. `requireScope = true` makes
every header name one, which only suits a project whose scopes cover every
file.

Starling tells the forge from the origin remote: `github.com` is GitHub,
any other host is Forgejo. Where that is wrong, or Forgejo's API is not at
the remote's host, say so:

```ini
[forge]
	kind = forgejo
	url = https://git.example.org
```

The CI check of the commits runs on `ubuntu-latest`. To run it elsewhere,
set the Actions variable `STARLING_RUNNER` to the label of another runner,
in the settings of the repository or its organization, on GitHub or on
Forgejo. Updates leave it alone. It holds one label, not a list.

- The runner needs `git`, a POSIX `sh` and `awk`, and has to be able to run
  `actions/checkout`, a JavaScript action.
- When no runner has the label, the check stays queued and never reports a
  result.
- Do not use a self-hosted runner for a public repository: a pull request
  from a fork can run its own code on it. A variable set on an organization
  can reach its public repositories too: limit it to the private ones where
  the forge allows that, or set it on each repository instead.

## Skills

In Claude Code, a skill's name is its slash command: `/implement-issue 456`,
or `/implement-issue 456 --base develop` to build on and target another
branch than the default.
OpenCode offers each skill to the model by its description, and `@<name>`
names one. No skill merges a pull request.

| Skill                    | What it does                                                                 | Ends at                         |
| ------------------------ | ---------------------------------------------------------------------------- | ------------------------------- |
| `implement-issue`        | Implements an issue with tests, splitting larger work into a stack.          | Draft pull requests             |
| `refine-draft-issues`    | Turns a rough issue into scope, acceptance criteria and validation.          | Updated issue                   |
| `triage-issue`           | Sets an issue's type, labels, fields and relationships.                      | Metadata set                    |
| `commit-changes`         | Commits one topic at a time, with messages that pass the check.              | Local commits, never pushed     |
| `open-pr`                | Checks a finished branch, fills in the template and opens a pull request.    | Draft pull request              |
| `apply-review-findings`  | Checks review findings against the code and applies the ones that hold.      | Folded, pushed commits          |
| `resolve-review-threads` | Answers every unresolved review thread, changing code where a remark holds.  | Threads replied to and resolved |
| `finish-pr`              | Folds fixups, rebases, waits for CI and marks the pull request ready.        | Ready pull request              |
| `ship-issue`             | Implements an issue, has a fresh agent review it and applies the findings.   | Ready pull requests             |
| `clean-merged-branches`  | Deletes local branches whose work is on the base branch, after confirmation. | Deleted branches                |
| `adopt-starling`         | Fits a repository's own skills, rules and hooks to the installed Starling.   | Changed files, never committed  |
| `write-skill`            | Creates or changes a skill by Starling's rules.                              | Skill files                     |
| `test-skill`             | Lints and validates skills, and runs their evals if you agree.               | Report                          |

## Agents

I use Starling with Claude Code, Codex, OpenCode and Antigravity CLI
(`agy`).

- **Claude Code** reads the rules in `AGENTS.md`, loads the linked skills,
  and runs the hooks in `.claude/settings.json`.
- **Codex** reads the rules in `AGENTS.md` and finds the skills in
  `.agents/skills`. It runs Starling's approved project hooks from
  `.codex/hooks.json`. In `ship-issue` a fresh subagent uses its built-in
  `$review-agent` skill and returns findings for the orchestrator to apply.
- **OpenCode** reads `AGENTS.md` and finds the skills in `.claude/skills`
  and `.agents/skills`. Its plugin in `.opencode/plugins/starling/`
  activates the hooks when the project loads and runs the bypass guard,
  because OpenCode reads neither `.claude/settings.json` nor
  `.agents/hooks.json`. Tested with OpenCode 2.4.1. In `ship-issue` it
  spawns the reviewer with the `subagent` tool; the reviewer does its own
  review, since OpenCode has no `/code-review`.
- **Antigravity CLI** reads `AGENTS.md`, finds the skills in `.agents/skills`
  and runs the hooks in `.agents/hooks.json`.
  In `ship-issue` its reviewer reviews by itself, since Antigravity CLI has
  no `/code-review`.

## Working on Starling

`.starling/` here is the source of what repositories receive. `AGENTS.md`
holds the conventions for working in this repository, including evals and
releases.

```sh
sh tests/run
```

With an authenticated Codex CLI and `jq`, `sh tests/codex-smoke` checks
instruction and skill discovery, hook activation, and the independent review
handoff in scratch repositories. It runs live Codex sessions.

To try a change in another repository before releasing it:

```sh
.starling/bin/update --from path/to/starling
```

Planned work is in the [issues](https://github.com/birdhimself/starling/issues).

## License

MIT. See [LICENSE](LICENSE).
