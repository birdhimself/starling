# Design

What Starling decided, and why. The [README](../README.md) explains how to
use it. When a decision changes, change it here, in the same change that
implements it, rather than working around it.

## Purpose

Starling holds the agent instructions, skills, scripts and checks shared
across my repositories, so they are written once instead of repeated per
project and do not drift apart. It serves every coding agent, not only
Claude Code: Codex, OpenCode, Antigravity CLI and others read the same
files.

## Installation model

- **Per repository, by choice.** Starling is installed into a repository
  deliberately. Nothing is installed per user or per machine: no global git
  hooks path, nothing on `PATH`, nothing in `~/.claude` or `~/.codex`. It is
  only used in my own repositories.
- **A copy, not a submodule.** The installer copies the `.starling/` folder
  into the repository, where it is committed. A submodule would have to be
  initialized in every checkout (clones, CI, every `git worktree add`, dev
  containers, hosted agent sessions), and forgetting fails silently: an
  empty folder means no hooks and no skills. A copy moves that cost to
  updates, which are rarer and run by a script. Update diffs also show
  exactly what changed in the instructions.
- **`.starling/` is managed as a whole.** An update deletes and replaces it,
  and `.starling/VERSION` records the installed version. Never edit files in
  it inside a consuming repository; change them in this repository. Local
  edits are overwritten, visibly, in the update's diff.
- **Why the name.** `.agents/` was the first idea, but Codex already reads
  repository skills from `.agents/skills`. Starling needs a folder no tool
  claims.

## Layout in a consuming repository

```
.starling/                       # managed as a whole, replaced on update
├── VERSION
├── AGENTS.md                    # the shared instructions
├── bin/                         # scripts: check-commit-msg, update, ...
├── hooks/                       # git hooks: commit-msg, ...
├── skills/<name>/               # shared skills
├── claude-settings.json         # merged into .claude/settings.json
├── agents-hooks.json            # merged into .agents/hooks.json
├── codex-hooks.json             # merged into .codex/hooks.json
├── opencode/plugins/starling/   # the OpenCode plugin, copied as it is
└── workflows/<forge>/           # copied to where the forge reads them
.claude/skills/<name>  -> ../../.starling/skills/<name>   # for Claude Code
.agents/skills/<name>  -> ../../.starling/skills/<name>   # for Codex,
                                 # OpenCode and Antigravity CLI
.agents/hooks.json                                        # Antigravity CLI's hooks
.codex/hooks.json                                         # Codex's hooks
.opencode/plugins/starling/                               # OpenCode's plugin
.github/workflows/starling-commits.yml                    # CI commit check,
                                 # on Forgejo in .forgejo/workflows/
.starling.conf                   # optional, owned by the project
AGENTS.md                        # owned by the project, plus the managed shared rules
```

Starling also writes a few files outside `.starling/`: the skill links, the
shared block in `AGENTS.md`, its entries in `.claude/settings.json` and
`.codex/hooks.json`, its hook set in `.agents/hooks.json`, the OpenCode
plugin and the CI workflow.
The installer and the updater own exactly those paths and rewrite them on
every update. Everything else belongs to the project, including its own
skills and `.starling.conf`.

## Install and update

- `install` (repository root) bootstraps: it clones Starling's `main`
  shallowly into the git directory and runs that copy's
  `.starling/bin/update`. It is standalone, so `curl ... | sh` works.
- `.starling/bin/update` finds the newest `vX.Y.Z` tag with `git ls-remote`,
  clones it with `--depth 1 --branch` into the git directory (no temporary
  directory, which sandboxes may refuse), and runs the new version's
  `.starling/bin/integrate`, so an update always uses the new version's
  integration. Only git is needed. `STARLING_REPO` overrides the source; the
  tests use a local repository with tags.
- `integrate` replaces `.starling/` (remove, then copy, so a script still
  running from the old copy keeps its file), writes `.starling/VERSION`, and
  sets up what Starling owns outside it: the shared rules in `AGENTS.md`
  (a lone `CLAUDE.md` is renamed to `AGENTS.md`), skill links
  (pruned when a skill is gone; a project's own entry of the same name is
  left alone and reported), the OpenCode plugin
  (`.opencode/plugins/starling/`, replaced whole and removed when the source
  has none; the project's other plugins stay), `starling-*.yml` workflows
  (those of the repository's forge, see Forges, with the default branch from
  `origin/HEAD`; pruned when gone or installed for the other forge),
  `.claude/settings.json`
  (created, or merged with `jq`: Starling's attribution keys, without the
  empty `commit` and `pr` of earlier versions, and hook
  commands under `.starling/bin/` replaced; without `jq`, a note),
  `.agents/hooks.json` (created, or its `starling` hook set replaced with
  `jq`; without `jq`, a note), `.codex/hooks.json` (created or merged with
  `jq`; without `jq`, a note), and hook activation (its note passed on).
- Formatters and bots: every update replaces `.starling/`, the OpenCode
  plugin and the workflows, so a project's tools must leave them alone. In a
  project that uses Prettier (a Prettier config or ignore file, or
  `prettier` in `package.json`), `integrate` appends `.starling/` and
  `.opencode/plugins/starling/` to `.prettierignore` with a comment, once,
  and notes when `jq` rewrote an existing `.claude/settings.json`, whose
  layout Prettier may change. The payload is Prettier-clean with default
  options anyway; Starling's CI checks it with a pinned Prettier. For
  Renovate it prints a `packageRules` entry (`matchFileNames` for
  `.starling/**` and `.github/workflows/starling-*.yml`, `enabled: false`;
  on Forgejo the workflows' path there) until the config mentions that
  workflow path; `sh` and `awk` cannot edit JSON5 safely, so it does not add
  the entry itself.
- The summary ends with a hint at the `adopt-starling` skill, by the path
  of its file, when a first install finds agent instructions or skills of
  the project's own, and when an update brought skills, which it names.
  The installer cannot judge what they replace; see Skills.
- Nothing is committed: the summary lists the changes and the header to use
  (`build: install Starling vX.Y.Z`, `build: update Starling to vX.Y.Z`).
  Both refuse uncommitted changes to tracked files, so the diff stands
  alone, and refuse Starling's own repository.
- husky is reported, not migrated: removing it touches `package.json` and
  the lockfile, which needs npm.
- Releases are `vX.Y.Z` tags. A change reaches other repositories only once
  it is tagged, and each repository moves when it runs the update.

## Project configuration: `.starling.conf`

What a project decides for itself lives in `.starling.conf` at the
repository root, outside `.starling/` so updates never touch it. The
installer does not create it; a project adds it when it needs a setting.

- Format: git's config format, read with `git config --file`. git is already
  required, so there is no parser to write, and the format has sections,
  comments and multi-valued keys.
- `commit.scopes`: the scopes commit headers may use, separated by spaces;
  several `scopes` lines add up. Without it, headers take no scope.
- `commit.requireScope` (boolean, default false): every header must have a
  listed scope, except the messages git writes itself. Only for projects
  whose scopes cover every file; with package scopes only, docs and CI
  commits would have none to use. Setting it without a list is a
  configuration error (exit 2).
- Starling defines no scopes and suggests none. Scopes describe a project's
  structure, so only the project can name them.
- Agents never add scopes to `.starling.conf` to make a commit pass.
- `forge.kind` (`github` or `forgejo`) and `forge.url` (where a Forgejo's
  API is, such as `https://git.example.org`): only where the origin remote
  does not say; see Forges.

## Delivering the shared instructions

Install and update insert the contents of `.starling/AGENTS.md` between
Starling's markers in the root `AGENTS.md`. New blocks go after the first
title, or at the beginning of a file without one. An update replaces the
block in place, preserving the project's instructions. A missing or
duplicated marker stops integration before replacing the payload.

Earlier versions wrote an import for Claude Code and Antigravity CLI.
Codex saw the path as text and had to choose to read it. Codex CLI 0.166.0
missed the shared file in one of three initial probes. Codex CLI 0.177.3
read it in five of six trials with ordinary tasks and skipped it for a
one-word greeting, missing the fixture's response rule. The generated
block makes the shared text part of the project instructions directly,
even before the user trusts any Codex hooks.

The installer replaces either form of its old import, including wrapped
versions, and leaves project-written instructions around it intact.
When downgrading to a release that used imports, remove the generated
block so the old release loads its own shared rules.

## Shared rules: `.starling/AGENTS.md`

Rules that hold in every repository and every task; procedures go into
skills. A project's `AGENTS.md` may refine them. Starling's own does:
`.starling/` is its source, so the rule against editing it does not apply
there.

- Questions are asked in one round, up front, so that long work can then run
  unattended.
- Pull request and issue titles are plain sentences. Conventional Commits
  are for commits only, and rebase merges keep titles out of the history.
- Text an agent posts ends with `🤖 Generated with <agent> using <model>`,
  because Claude Code's own line names no model and covers only pull
  requests.
- Agent instructions go in `AGENTS.md`, never `CLAUDE.md`, since Claude Code
  and Codex both read it. A test checks that every `.starling/` path named
  in `.starling/**/*.md` and in this documentation exists.

Considered and left to projects: reading an issue's whole comment thread,
showing visual options rendered, reporting measured results, and rules for
lean implementations.

## Forges

Starling works in repositories on GitHub and on Forgejo.

- **One wrapper.** `.starling/bin/forge` is the only place that knows the
  forge. Skills and scripts call its subcommands and name no forge's tool,
  so no skill shows a command that does nothing in the repository it runs
  in. The alternatives were skills that keep `gh` commands with a note on
  what to run on Forgejo instead, and a command file per forge: both leave
  the agent to translate, which a smaller model does worst.
- **The forge comes from the origin remote.** `github.com` is GitHub, any
  other host is Forgejo, and `forge.kind` in `.starling.conf` says
  otherwise, for instance for a GitHub Enterprise host.
- **GitHub through `gh`, Forgejo through its REST API** with `curl` and
  `jq`. Forgejo's own command line tool, `fj`, prints no JSON, has no
  command for a raw API call and cannot answer review threads; `tea` is
  Gitea's, and the smaller tools have one maintainer each and no packages.
  The API is versioned and documented, and `curl` and `jq` are easier to
  have in a container than a build of a Rust or Go tool.
- **The API's address** is the remote's host: with the remote's scheme and
  port for `http` and `https`, with `https` and no port for `ssh`, whose
  port is not the web server's. A path in front of the owner is kept, for
  a Forgejo served below one. `forge.url` in `.starling.conf` overrides it.
- **The token** is `FORGEJO_TOKEN`, else the password git's credential
  helper holds for that host, so a clone that pushes over `https` needs no
  second setup. It is handed to `curl` on standard input, never as an
  argument, where a process list would show it.
- **Subcommands print the same on both forges.** `pr view` prints
  `Key: value` lines, `pr list` and `pr checks` one line per item, so that
  a script reads them with `sed` and `awk` and a skill describes them
  once. A description is printed only on request and last, so that no line
  of it can pass for one of the facts above it.
- **Drafts.** On Forgejo a draft is a title that starts with `WIP:` or
  `[WIP]`. The wrapper adds the prefix for `pr create --draft`, keeps it
  when a draft's title is edited, removes it for `pr ready`, and prints
  titles without it, so skills never see it.
- **Forks.** When the origin remote is a fork, issues and pull requests
  are its parent's, and `pr create` opens the pull request there from
  `owner:branch`, which is how an account without write access
  contributes. `gh` resolves the same on GitHub.
- **CI on Forgejo is read from commit statuses,** not from Actions runs:
  other CI systems report there too, and each run of a check writes a
  status with a new id, which is what `finish-pr`'s `wait-ci` needs to
  see the run that marking a pull request ready starts. Forgejo's API
  has no job logs, so `pr checks --log-failed` reads them from the web
  route of the job a failed status links to.
- **What a forge lacks, the wrapper refuses by name.** Forgejo has no
  issue types, no sub-issues and no issue fields. `--type` and `issue sub`
  fail there and say so, and `issue view` and `issue relations` print "not
  on this forge" in their place, so an agent never mistakes a missing
  concept for an empty one. What stands in, such as a label for the type
  or a task list for the parts, is the repository's choice and belongs in
  the policy of `triage-issue`; Starling picks none. Issue fields exist on
  GitHub only and keep going through `forge api`, with ids from the
  policy.
- **Review threads.** GitHub has thread objects, in GraphQL only. Forgejo
  has none: the comments on one line of one file are a conversation, so
  the wrapper groups them, names a thread after its first comment, and
  replies with a review of one comment on that line. Forgejo's API cannot
  resolve a conversation, so `pr resolve` fails there by name and
  `resolve-review-threads` reports the threads it answered but could not
  resolve.
- **Stacks.** On GitHub `forge stack` is the `gh stack` extension, passed
  through, because GitHub has stacks of its own that merge in one step. On
  Forgejo a stack is only a chain of pull requests, each based on the
  branch below, so the wrapper keeps it: the order in a file in the git
  directory, as `gh stack` keeps its own, and with each branch the tip the
  branch below had when it was last put onto it. A rebase replays what
  follows that tip, which is what makes an amended lower branch work:
  rebasing onto the new branch alone would replay the old versions of its
  commits and conflict. `stack sync` drops a branch whose pull request
  merged and sets the bases, since Forgejo does not move a pull request
  off a merged base by itself. `stack merge` fails there: the pull
  requests merge one at a time.
- **Reviews in Antigravity CLI and OpenCode.** `ship-issue` keeps its
  independent review there: the reviewer is a subagent with a fresh context
  (`invoke_subagent` in Antigravity CLI, `subagent` in OpenCode), in a
  worktree that the orchestrator creates with `git worktree add`, so that
  it depends on no workspace feature of the agent. OpenCode's worktree
  lives in `.opencode/worktrees/`, inside the repository, so that the
  reviewer's file tools can reach it; the orchestrator adds that folder to
  `info/exclude`, since `git status` would otherwise list it and `git add`
  stage it as an embedded repository. Neither has `/code-review`, so the
  reviewer prompt holds a short review procedure for them, with the same
  output. The other choices were a skill that ships without review and a
  `ship-issue` that drops the review where it cannot spawn a reviewer;
  both would mark pull requests ready that nobody but their author read.
- **Reviews in Codex.** The orchestrator creates a detached worktree at
  the pull request head, resolves the fetched base to a commit and spawns
  a subagent without parent conversation history. The subagent uses
  `$review-agent` and returns findings. The orchestrator applies accepted
  fixes through `apply-review-findings`.
- **Reviews take a range, not a pull request number.** The reviewer runs
  on `origin/<base>...<head commit>`: Claude Code's `/code-review` command
  takes it as its argument, and the other reviewers read the diff
  themselves. A number makes `/code-review` look the pull request up
  itself, which it can only do on some forges, and the range is also the
  right diff for a pull request in a stack, whose base is not the default
  branch.
- **Scripts find the wrapper next to themselves,** and `STARLING_FORGE`
  names another one, which is how the tests put a fake in its place. The
  wrapper itself is tested against a fake `curl` and a fake `gh`.
- **Workflows per forge.** `.starling/workflows/github/` goes to
  `.github/workflows/` and `.starling/workflows/forgejo/` to
  `.forgejo/workflows/`. Forgejo Actions would also run a file in
  `.github/workflows/`, but the commit check must differ there; see
  Enforcement. Without an origin remote the installer cannot tell the
  forge, installs GitHub's workflows and says so.

## Scripts

Scripts are POSIX `sh`, POSIX `awk` and git only, except for what reaches
the forge: `gh` on GitHub, `curl` and `jq` on Forgejo. No Node, Python or
compiled binaries: agents run in dev containers that may have only Go or
only Node, a binary would need one build per platform, and git needs `sh` to
run hooks anyway, so `sh` exists wherever a hook runs.

- Count line lengths in characters, not bytes. Under `LC_ALL=C`, `awk` sees
  UTF-8 bytes, and every byte in 0x80-0xBF continues a character:
  `characters = length(s) - gsub(/[\200-\277]/, "", copy)`.
- Ask git rather than re-implementing it, e.g.
  `git interpret-trailers --parse` for trailers and `git stripspace` for
  comment handling.
- Output is written for the model: silent on success; on failure, the line
  and how to fix it. Exit 0 for success, 1 for a broken rule, 2 for usage
  errors. Never interactive. Destructive actions get a dry run.
- File names: a script that runs as a command (`#!/bin/sh`, executable) has
  no extension, so callers do not depend on its language:
  `check-commit-msg`, `scripts/context`, `tests/run`. Git hooks must have
  git's exact name anyway. A file that is sourced or handed to an
  interpreter has `.sh`, no `#!` line and no executable bit:
  `evals/commit-changes/fixture.sh` and each case's `scaffold.sh`, which the
  eval runner starts as `bash scaffold.sh`. This follows the Google Shell
  Style Guide.
- No temporary files: keep data in variables and pipes. Sandboxes refuse
  writes to the system's temporary directory, and a bare `mktemp` ignores
  `TMPDIR` on macOS. Where a skill needs a file, it uses
  `mktemp "${TMPDIR:-/tmp}/name.XXXXXX"`. A test enforces this for scripts.
- Every script has tests in `tests/`, run with `sh tests/run`.

## Commit conventions

The `commit-changes` skill describes the format, and
`.starling/bin/check-commit-msg` enforces it. The reasons:

- **No `chore`.** It becomes a catch-all for anything without an obvious
  type. Instead: dependencies, lockfiles and tooling `build`, CI `ci`,
  documentation and agent instructions `docs`. If no type fits, the commit
  probably mixes topics and should be split.
- **A body is always required.** It says what changed and why, the cause and
  the mechanism, so that a reader of `git log` understands the change
  without the diff.
- **Trailers are one block, the last paragraph.** git only reads the last
  paragraph as trailers, so a blank line between `Refs:` and
  `Co-authored-by:` silently turns `Refs:` into body text. Allowed keys, in
  exactly this casing: `Refs`, `Co-authored-by`, `Signed-off-by`.
- **`Co-authored-by` means an AI wrote or co-wrote the change.** Writing only
  the message does not count: an agent committing someone else's edits adds
  no trailer. Use the model's full name or identifier from the session or
  the maintainer, including version and variant. An agent that lacks
  the exact model asks up front with its other questions, never mid-run:
  it then uses the most precise name it has and reports that. Git checks
  the trailer's format. Its contents depend on session information Git
  does not have.
- **The address is the one the vendor publishes, else
  `noreply@<vendor>.invalid`.** The rules name no vendor's address as a
  rule, only in examples, so that every model follows the same rule and a
  changed address needs no change here. Anthropic's is the one Claude
  Code writes in its own trailer; Google publishes none for Gemini or
  Antigravity CLI. GitHub credits a commit to whoever verified the
  trailer's address, and the addresses in use credit the wrong one:
  `antigravity@google.com` reaches a personal account, and the Gemini
  Code Assist bot's noreply address names another product. Nobody can
  verify an address at the reserved `.invalid` domain (RFC 2606), so the
  trailer names the model, `git log` still finds it, and GitHub credits
  no one. Leaving the trailer out instead, as an earlier rule said,
  hid which commits an AI wrote. Once Google publishes an address,
  agents use it without a change to the rules.
- **Closing keywords** such as `Closes #123` belong in the pull request
  body, not in commits.
- **`fixup!`, `squash!` and `amend!` commits** and git's own `Revert "..."`
  and `Merge ...` messages are exempt from the format, but ready pull
  requests and pushes to the default branch reject fixups and merges.

## Enforcement

Rules that must hold are enforced; instructions explain them.

| Layer                            | What                                                                          | Catches                                                       |
| -------------------------------- | ----------------------------------------------------------------------------- | ------------------------------------------------------------- |
| `.starling/bin/check-commit-msg` | the single implementation of the commit rules                                 | used by all layers below                                      |
| commit-msg hook                  | `.starling/hooks/commit-msg` via `core.hooksPath`                             | every local commit                                            |
| agent hooks                      | `.starling/bin/deny-hook-bypass` in Claude Code, Codex, Antigravity CLI and OpenCode | agents getting around the hooks                               |
| CI workflow                      | runs the checker over the pushed range                                        | everything else: web edits, bots, clones without active hooks |

- `core.hooksPath` is local git config, so each clone must activate the
  hooks once: `.starling/bin/activate-hooks`. Claude Code runs it at the
  start of every session (local, container and web), Antigravity CLI at the
  first prompt of every conversation, and OpenCode's plugin when it loads
  the project. Codex runs it once Starling's project hooks are trusted. People
  can run it after cloning, or a dev container's `postCreateCommand` or a Node `prepare`
  script does (`test ! -d .starling || sh .starling/bin/activate-hooks || true`:
  npm runs `prepare` on every `npm ci`, also in Docker builds that leave
  `.starling/` out, so the test keeps those quiet). It sets the path only
  when it is unset, and leaves it quietly when it already leads to
  Starling's hooks: `.starling/hooks`, or another path to the same
  directory, such as the absolute path that a tool setting up git
  worktrees writes so that every worktree uses the main checkout's hooks
  (from a linked worktree, the main checkout's `.starling/hooks` counts
  too). Matching only the literal relative path called that a foreign
  tool's path and printed a false warning. When another tool set it
  (husky sets `.husky/_` and resets it on every `npm install`), it changes
  nothing and prints a note, which reaches the model at session start; CI is
  the backstop until the project moves its hooks to `.githooks/` and drops
  that tool. Dropping the tool leaves its `core.hooksPath` behind, so the
  note ends with the command that takes over:
  `git config --unset core.hooksPath && .starling/bin/activate-hooks`.
- Project hooks live in `.githooks/<name>`. Each of Starling's hooks runs
  its own check, if it has one, then `.githooks/<name>` if it exists and is
  executable (`.starling/bin/run-project-hook`), with the hook's arguments
  and standard input. Forwarded: pre-commit, pre-merge-commit,
  prepare-commit-msg, commit-msg, post-commit, pre-rebase, post-checkout,
  post-merge, post-rewrite, pre-push. Rarer hooks need a file in
  `.starling/hooks/`. Hooks in `.git/hooks/` stop running, as with any
  `core.hooksPath`, and so do the hooks Git LFS installs there.
- The bypass guard blocks `--no-verify` on any git command, `git commit -n`
  (also inside `-anm`), `-c`/`--config-env` overrides of `core.hooksPath` or
  `hook.*`, `GIT_CONFIG_PARAMETERS`/`GIT_CONFIG_COUNT` in front of git, and
  `git config` changes to `core.hooksPath` (except to `.starling/hooks`) or
  `hook.*`. It splits the command as a shell does, including heredocs and
  `$(...)`, so Claude Code's usual `git commit -m "$(cat <<'EOF' ...)"`
  passes even when the message mentions `-n` or `--no-verify`. Input it
  cannot read is allowed; it is a guard, not the enforcement. Not caught:
  git aliases, `sh -c`, `xargs`. Fixture commands in
  `tests/deny-hook-bypass/` pin the behavior, each in the hook input of
  both agents. It reads the command from the first `command` key (Claude
  Code's `tool_input.command`) or `CommandLine` key (Antigravity CLI's
  `toolCall.args.CommandLine`), and both agents block the tool on exit 2
  and show its standard error to the model.
- The CI workflow (`.starling/workflows/github/starling-commits.yml`,
  installed as `.github/workflows/starling-commits.yml`; Starling's own copy
  is identical, which a test checks) runs the checker vendored in the same
  repository, so CI and the local hook always run the same version. No setup
  step: git and `sh` are on the runner.
  - Drafts skip the check under a different name: a skipped check counts as
    passing for branch protection, which goes by the latest check of each
    name, so it must never share the real name. GitHub does not evaluate the
    `name:` expression of a skipped job, so a draft's check shows the raw
    expression rather than `Check commits (draft)`. Ugly, but it differs
    from `Check commits`, which is what matters. Evaluating it would mean
    running the job on drafts with every step skipped, a billed runner
    minute per draft push in a private repository.
  - Actions are pinned to a commit with the version as a comment
    (`actions/checkout@<sha> # v7.0.1`), in the template and in Starling's
    own workflows, since a tag can be moved to other code. Starling bumps
    them in its releases; projects' Renovate leaves the file alone.
  - The runner is the Actions variable `STARLING_RUNNER`, by default
    `ubuntu-latest`. An update replaces the workflow, so a choice made in
    the file would be lost, while a variable lives in the settings of the
    repository or organization. A private repository on GitHub may want its
    own runner, since GitHub bills hosted jobs by the minute, rounded up
    per job, and this job is short and runs often. The variable holds one
    label; a list would need `fromJSON` and is left out.
  - Drafts get their own concurrency group, so a draft's late run cannot
    cancel the run that checks the pull request once it is ready.
  - Ready pull requests and pushes to the default branch reject merge and
    `fixup!` commits (`--reject-merges --reject-fixups`).
  - A final step fails when no range was read (a push that created the
    branch, any other event): a skipped step reports success, and a merge
    gate must not.
  - The template names `main`; the installer puts in the repository's
    default branch when it differs.
  - On Forgejo (`.starling/workflows/forgejo/starling-commits.yml`) the job
    never skips. Forgejo reports a skipped job as a successful check under
    the job's plain name, without evaluating a `name:` expression, so a
    draft's skipped check would stand in for the real one. A draft there is
    a title that starts with `WIP:`, and marking it ready is an edit of the
    title, with no event of its own. So the workflow also runs on `edited`,
    and checks a draft without `--reject-fixups` and a ready pull request
    with it: the run that the title's edit starts is the one that gates the
    merge. Forgejo refuses to merge a draft by itself.
- The checker replaces commitlint. commitlint's parser reads body lines such
  as `Note: ...` as the start of the footer and then reports misleading
  errors; the checker uses git's own trailer parsing instead.

## Claude Code settings

`.starling/claude-settings.json`, merged into the project's
`.claude/settings.json` by the installer (with `jq`; without it, the
installer says what to merge). Starling's own `.claude/settings.json` is the
same file, which a test checks.

- `attribution.commit` and `attribution.pr` are not set. The shared rules
  ask for their own lines instead of Claude Code's: a `Co-authored-by`
  trailer with correct casing and the actual model name, and a line under
  every pull request, issue, comment and review an agent posts. A fixed
  attribution text could not name the model. Starling used to set both to
  `""` to turn Claude Code's lines off, but with that value Claude Code told
  the session to add no attribution lines "even if a CLAUDE.md or memory
  rule asks for attribution lines", and agents then left out Starling's
  lines too. Unset, the documented behaviour is that the project's own
  instructions about attribution take precedence over Claude Code's lines.
  `integrate` removes the empty strings an earlier version put in a
  project's settings, and leaves any other value alone.
- `attribution.sessionUrl: false`: no `Claude-Session` trailer or pull
  request link.
- `SessionStart` runs `activate-hooks || true`: exit 0 is what lets its
  output into the model's context. `PreToolUse` on Bash runs
  `deny-hook-bypass`; exit 2 blocks the command and shows the reason to the
  model. Both use `"$CLAUDE_PROJECT_DIR"`.

## Antigravity CLI hooks

`.starling/agents-hooks.json`, merged into the project's
`.agents/hooks.json` by the installer (with `jq`; without it, the
installer says what to merge). Starling's own `.agents/hooks.json` is the
same file, which a test checks.

- Antigravity CLI reads named hook sets from `.agents/hooks.json`, so
  Starling owns the set named `starling` and replaces it whole on every
  update; the project's own sets stay. Claude Code's settings have no such
  names, which is why their merge picks out commands under `.starling/bin/`
  instead.
- It runs each command with `sh -c` in the directory of that `hooks.json`,
  so the commands start with `../.starling/bin/`. It has no variable like
  `$CLAUDE_PROJECT_DIR`.
- `SessionStart` runs `activate-hooks || true`. It fires at the first
  prompt of a conversation and after `/clear`, not on `--continue` or
  `/compact`, which is enough: `core.hooksPath` stays set in the clone.
- `PreToolUse` on `run_command`, its shell tool, runs `deny-hook-bypass`.
  A hook that prints nothing and exits 0 leaves the decision to the normal
  permissions; one that prints `{}` would deny every command, so the guard
  must stay silent when it allows.

## Codex hooks

`.starling/codex-hooks.json` is installed as `.codex/hooks.json`. With
`jq`, updates replace Starling's hook commands and retain the other
project hooks. A hook is Starling's when its command is under
`.starling/bin/` or its status message starts with `Starling: `, so a hook
that a later version rewords or retires does not stay behind. Codex loads
the hooks in a trusted project after the user reviews and trusts each
definition in `/hooks`.

- `SessionStart` uses `activate-hooks`. It exits successfully so a note
  about an existing hooks path can reach the model.
- `PreToolUse` matches `Bash`, including Codex's unified shell tool. It
  passes `tool_input.command` on standard input to `deny-hook-bypass`.
  Codex blocks the call when the guard exits 2 and reports its stderr.
- `UserPromptSubmit` and `SubagentStart` read the active model identifier
  from Codex's hook input and pass it to the agent as attribution context.
  Receiving the model with the prompt or subagent avoids relying on the
  startup model after a model switch or in a subagent with its own model.
- The commands resolve the Git root so a launch in a subdirectory uses
  the scripts of the current checkout or linked worktree. If Codex inherits
  the hook definitions into a worktree whose commit predates Starling,
  the commands exit successfully without running a script.

## OpenCode plugin

`.starling/opencode/plugins/starling/index.ts`, installed as
`.opencode/plugins/starling/index.ts` by `integrate`. OpenCode loads every
directory under `.opencode/plugins/`, so no configuration points at it, and
the installer makes no entry in an `opencode.json`.

- OpenCode reads neither `.claude/settings.json` nor `.agents/hooks.json`,
  so the hooks need a plugin. It does read `.claude/skills` and
  `.agents/skills` as compatibility sources, so the skill links serve it
  too, and no third link is made.
- The plugin runs `activate-hooks` in `setup`, when OpenCode loads the
  project, and keeps its output. Unlike Claude Code's `SessionStart`, a
  plugin's `setup` output does not reach the model, so the plugin adds the
  note to the instructions through the `context` hook. OpenCode rebuilds
  them for every model request, so the note goes in every time: added only
  once, it would reach the first request alone. The note is the husky
  warning or the reason activation failed.
- `tool.hook("execute.before")` runs `deny-hook-bypass` for the agent's
  `shell` tool, with the command in Claude Code's hook input shape, and
  throws the guard's standard error on exit 2. OpenCode shows that message
  to the model, as both other agents do. It must not be the shell hook:
  `create.before` runs after the tool hook, and a command the tool hook
  blocks never reaches it.
- The plugin is replaced whole on every update, and Prettier is told to
  leave it alone, like `.starling/`. The project's other plugins stay.
- It is written for OpenCode V2 and tested with 2.4.1; an older OpenCode
  may not load it. The commit-msg hook and CI still check commits there.
- No command per skill. OpenCode attaches a skill when the model chooses
  its description or the user names it as `@<id>`; a command would add a
  second name for the same thing. None of Starling's skills needs a
  command's agent, model or subagent, and `ship-issue` spawns its reviewer
  itself.

## Skills

The rules for skills are in
`.starling/skills/write-skill/references/rules.md`, with
`.starling/skills/write-skill/references/evals.md` for eval cases, because
projects need them too. The lint in `test-skill` checks the mechanical ones,
a test keeps its verbs equal to the naming table, and another that none
of Starling's skills names `gh`. The reasons behind
them:

- **Where skills live.** Starling's are in `.starling/skills/`, linked from
  `.claude/skills/` and `.agents/skills/`. A project's own are in
  `.agents/skills/<name>/`, where Codex, OpenCode and Antigravity CLI find
  them, linked from `.claude/skills/<name>` for Claude Code. Claude Code's
  validator does not read links, so a project's `.agents/skills` (which
  also holds the links to Starling's skills) fails `--strict` on that
  warning alone, which `test-skill` treats as expected.
- **Policy files.** Starling's skills are generic and must not carry one
  repository's details. What a repository adds goes into
  `.agents/policy/<skill>.md`, which the skill reads when it runs, so it is
  not loaded into every session the way `AGENTS.md` is.
- **One purpose per skill.** Meta skills such as `ship-issue` chain focused
  skills by name and hold only the order, the hand-offs and the gates.
  Callers name a skill, never a file path or a step number, because paths
  and steps change.
- **No batch skill.** `ship-issue` takes one issue; several are shipped
  by running it once per issue. A skill that shipped several at once in
  parallel worktree agents was removed: it depended on Claude Code's
  agents and worktrees, was hard to carry to other agents, and saw little
  use.
- **A fixed verb table.** The verb in a name says where a skill ends, such
  as `commit-` at local commits and `ship-` at ready pull requests. It
  stays in Starling so that the words mean the same in every repository.
- **Scripts for facts, prose for judgment.** Scripts gather state, validate
  and perform mechanical actions. Anything that must never happen is a hook
  or a CI check, not a sentence in a skill.
- **Adoption is a skill, not the installer's job.** The installer is `sh`
  and does what needs no judgment. Deciding which of a repository's skills
  one of Starling's replaces, what belongs in a policy file and which lines
  of `AGENTS.md` the shared rules made redundant needs a reader, so the
  `adopt-starling` skill does it, after an install and again after any
  update. It ships in `.starling/`, so it always describes the installed
  version, which a prompt in the README could not, and it has eval cases.
  Its `survey` script gathers the facts, including what each policy file
  may hold, read from the skills themselves. It proposes everything in one
  round, writes only what was confirmed and commits nothing, like the
  installer. It never moves into a policy what the repository did not
  already say. The shared rules name the skill, because a smaller model
  asked what an update replaced otherwise compared the files by hand. `adopt-` is its own verb because none of the others ends at
  uncommitted changes to a repository's setup.
- **Evals are asked about.** `test-skill` lints and validates every time and
  asks before running eval cases, because they take minutes and the runner
  reports a cost. `write-skill` writes cases where an eval setup exists and
  asks whether to set one up otherwise.
- **Evals run on a smaller model.** The eval command passes
  `--model sonnet`, so cases do not run on the session's model. A skill that
  only the strongest model follows fails in the sessions that use a smaller
  one, and the smaller model makes a suite cheaper to run. The judge stays
  on Sonnet as well: Haiku's verdicts were less reliable.
- **Sources.** Anthropic's best practices for skills are the spec, together
  with these rules. Anthropic's `skill-creator` is a source of testing
  ideas, not a style model.

## Testing skills

- `claude plugin eval` runs eval cases headlessly, from
  `evals/<skill>/<case>/case.yaml`. Graders: `regex` (on the trace, the last
  message or a file; `contains`, `not_contains`, `count:N`), `tool_used`
  (tool, `input_match`, `min`, `max`), `tool_order`, `file_exists`, `llm` (a
  judge votes three times; Haiku by default, Sonnet is more reliable),
  `baseline`.
- The runner loads only the plugin under test, never project skills.
  `.claude-plugin/plugin.json` at the repository root points `skills` at
  `.starling/skills`, so the skills load as `starling:<name>`. Cases run
  with `--ablation none`: under `with-without`, `tool_used: Skill` graders
  stop counting, and "must not run" cases would grade nothing.
- A case's `scaffold_script` runs (with `--scaffold`) as
  `bash <absolute path>` in the run's working directory with a fresh `HOME`,
  so `$0` finds Starling and the script builds the fixture repository in
  place.
  `evals/commit-changes/fixture.sh` builds a small project with `.starling/`
  copied in and an origin remote.
- The runner turns off every git hook (`core.hooksPath=/dev/null`,
  `hook.*.enabled=false`), and graders cannot run commands after a run. So
  cases grade what git writes itself: `.git/logs/HEAD` (one line per commit,
  amend and rebase step, e.g. `commit (amend): <subject>`,
  `rebase (fixup): <subject>`) and `.git/COMMIT_EDITMSG` (the last full
  message). The fixture empties both before the agent starts.
- Every item in a description's "Do not use for" becomes a case where the
  skill must not run.
- The verb's contract becomes graders, e.g. `review-` never edits
  (`tool_used: Edit, max: 0`), `commit-` never pushes.
- Mocks only cover MCP servers. Skills that call the forge or `git` need
  fixture repositories, built by the case's scaffold script. Their origin
  is a local path, which names no forge, so the fixture's `.starling.conf`
  says GitHub, which is then out of reach.
- When any description changes, re-run every skill's "must not run" cases,
  because descriptions compete. Pilot new cases with `--runs 1`: most first
  failures are grader bugs.

## Verified facts

Checked on 2026-11-07 and 2026-11-08 with Claude Code 2.1.319, Codex
0.166.0, git 2.54 and macOS 27.2.

- Claude Code reads `AGENTS.md` and resolves `@path` imports in it,
  including with file tools disabled.
- An `@path` import followed by a period (`@.starling/AGENTS.md.`) is not
  resolved; at the end of a line or on its own line it is.
- Codex reads `AGENTS.md` and leaves `@path` as text. Told in that line to
  read the file, it did so in 2 of 3 runs of a trivial task.
- Codex looks for repository skills in `.agents/skills`.
- Claude Code loads a skill from a symlinked `.claude/skills/<name>`
  directory, the same as from a copy.
- Claude Code runs project `SessionStart` and `PreToolUse` hooks in headless
  sessions.
- Claude Code settings: `attribution.commit` (the commit trailer text; `""`
  hides it, and was seen to make Claude Code tell the agent to add no
  attribution lines whatever the project's rules say), `attribution.pr`
  (the same for pull requests), `attribution.sessionUrl` (`false` drops the
  `Claude-Session` trailer and the pull request link).
- `git interpret-trailers --parse` reads only the last paragraph: a `Note:`
  line in the middle of the body is not a trailer, and a blank line between
  two trailers drops the first from the block.
- The `awk` character count works with the macOS `awk`, mawk, gawk and
  busybox `awk`.
- git hooks run in sandboxed Claude Code sessions; only the eval runner
  turns them off.
- In a sandboxed session, `git commit` fails when commits are signed through
  a 1Password agent: the sandbox cannot reach its socket.
- The eval runner's sandbox on macOS cannot run Apple's `/usr/bin/git`
  without another git on `PATH`, such as Homebrew's.

Checked on 2026-11-17 with Forgejo 15.0.11 and Forgejo Runner 12.13.2.

- Forgejo Actions runs a workflow from `.github/workflows/` when the
  repository has no `.forgejo/workflows/`, and resolves
  `actions/checkout` pinned to a commit.
- A pull request whose title starts with `WIP:` has `draft: true` in the
  API and in `github.event.pull_request.draft`.
- A skipped job sets a successful commit status, "Has been skipped", under
  the context `<workflow> / <job name> (<event>)`, with the job's plain
  name even where `name:` is an expression.
- Removing `WIP:` from the title sends `pull_request` with the type
  `edited`, and no `ready_for_review`.
- The run that an `edited` event starts writes a commit status with a new
  id under the same context.
- A pull request opened from a fork with the head `owner:branch` ran the
  base repository's workflow, and its status is on the head commit in the
  base repository.
- `<job's web path>/attempt/<n>/logs` serves a job's log to a request with
  an API token.
- `gh issue view --comments` prints only the comments, not the issue,
  when its output is not a terminal.
- Forgejo takes label names when labels are added to or removed from an
  issue or a pull request, and only label ids when an issue is created.
- Forgejo's API lists a review's comments with a `resolver`, null while
  unresolved, and has no endpoint that resolves one.
- After a pull request merged, the one based on its branch kept that
  base until it was set to the default branch through the API.
- An issue's dependencies are read at `issues/<n>/dependencies` and
  `issues/<n>/blocks`, and written with the other issue's owner,
  repository and number.

Checked on 2026-11-23 with Antigravity CLI 1.5.15 and Claude Code 2.1.330.

- Antigravity CLI loads `.agents/hooks.json` in print mode, also in a
  folder it was not told to trust, and runs each command in `.agents/` with
  one JSON object on standard input.
- Its `SessionStart` hook set `core.hooksPath` in a fresh clone, and a
  commit with the message `updated stuff` was then refused by the
  commit-msg hook.
- Its shell tool is `run_command`, with the command in
  `toolCall.args.CommandLine`. A `PreToolUse` hook that exits 2 blocks the
  tool, and its standard error reaches the model.
- Of a line that ends in `@.starling/AGENTS.md`, in
  `@[Starling](.starling/AGENTS.md)` or in both, separated by a space:
  Claude Code imports the file from the first and the third, Antigravity
  CLI from the second and the third. Each was asked to quote a rule without
  tools.
- Claude Code loads no project instructions in a folder it has not been
  told to trust, so a test of an import there finds nothing.
- Antigravity CLI finds skills in `.agents/skills/<name>/SKILL.md`, has
  subagents with a fresh context (`invoke_subagent`), and has no code
  review command.

Checked on 2026-11-28 with OpenCode 2.4.1.

- A directory at `.opencode/plugins/<name>/index.ts` loads without a
  `package.json` or an entry in `opencode.json`, and may import
  `@opencode/plugin`.
- `Plugin.define({ id, setup })` runs `setup` when OpenCode loads the
  project; `ctx.location.directory` is the directory of the location.
- `tool.hook("execute.before")` sees the agent's shell command as
  `tool: "shell"` and `input.command`. Throwing from it blocks the command
  and shows the thrown message to the model.
- `shell.hook("create.before")` runs after the tool hook for a command that
  is allowed, and not at all for one the tool hook blocked.
- `session.hook("context")` can add text to `event.system` for a model
  request, which is how the plugin surfaces `activate-hooks`' note.
  `event.system` is fresh for each request: OpenCode's own plugin pushes
  its worktree hint there on every call.

Checked on 2026-12-26 with Forgejo 15.0.11 and Forgejo Runner 12.13.2.

- Forgejo evaluates `vars` in `runs-on`, with `||` for a default: with the
  variable unset, the job ran on the default's runner, and with it set, on
  the runner with that label.
- While no runner has the label, the commit status stays pending, "Waiting
  to run".
