# Starling

Starling holds the agent instructions, skills, scripts and checks shared
across my repositories. It is installed into a repository as a `.starling/`
folder.

<!-- BEGIN STARLING SHARED RULES -->

# Shared rules

These rules come from [Starling](https://github.com/birdhimself/starling)
and apply to every repository that installs Starling. A repository's own
`AGENTS.md` may refine them for its project; its checks apply either way.

`.starling/` and `.opencode/plugins/starling/` are managed by Starling and
replaced on every update (`.starling/bin/update`). Never edit files in
them: changes belong in the Starling repository.

## Working with the maintainer

- Decide what the repository's conventions or the task already settle. Ask
  only about genuine judgment calls, all of them in one round and up front,
  each with the case for and against, so that long work can then run
  unattended.
- When the maintainer answers a question with a question of their own,
  answer it and wait for their reaction before presenting a plan for
  approval.
- Before long, multi-step work, write the steps down where they survive a
  full context, such as the issue or a plan file, and keep their status
  current as the work proceeds.
- Make a long-running job observable before starting it: progress at a
  granularity of minutes, and independent units spread over every core.

## Commits

- Commit with the `commit-changes` skill. Agents without skills follow
  `.starling/skills/commit-changes/SKILL.md`. The commit-msg hook and CI
  check every message with `.starling/bin/check-commit-msg`.
- Never bypass or switch off git hooks: no `--no-verify`, `git commit -n`
  or changes to `core.hooksPath`. A repository's own hooks go in
  `.githooks/<name>`, which Starling's hooks run after their own checks.
- When you, an AI model, wrote or co-wrote the code or text a commit
  changes, end its message with `Co-authored-by: <model> <address>` for the
  model that did the work, in exactly this casing, e.g.
  `Co-authored-by: Claude Opus 5.5 <noreply@anthropic.com>`. Use its full
  name or identifier as reported by the session or confirmed by the
  maintainer, including version and variant (for example, GPT-6.2-Sol).
  If all you know is a family name or the agent's name, ask for the exact
  model with your other questions before the work starts. Never stop
  running work to ask: use the most precise name you have and say so in
  your report. A model whose vendor publishes no address uses
  `noreply@<vendor>.invalid`, e.g.
  `Co-authored-by: Gemini 3 Pro <noreply@google.invalid>`. Committing
  someone else's edits does not count. This replaces any trailer your
  agent adds by default: write this one, and only this one.

## Branches and pull requests

- The default branch is protected: every change, an urgent fix included,
  goes through its own branch and pull request.
- History stays linear: never create merge commits. Update a branch by
  rebasing it onto the base branch; pull requests land with the forge's
  rebase merge.
- Pull request and issue titles are plain sentences, such as "Reject
  expired API tokens": Conventional Commits are for commits only, and rebase
  merges keep titles out of the history.
- A pull request body gives a summary, how the change was validated, and
  the issues it closes (`Closes #12`). Closing keywords belong there, not in
  commits. Do not hard-wrap paragraphs in pull request or issue bodies:
  the forge renders the line breaks.

## Text you post

- End every pull request, issue, comment, review or other text you post for
  the maintainer with a line that names you, the agent, and the model you
  run on, after a blank line: `🤖 Generated with <agent> using <model>`,
  e.g. `🤖 Generated with Claude Code using Claude Opus 5.5`. Use the same
  full model name or identifier as for commit attribution. If you have
  only the family name or no model information, name only the agent.
  When you edit such text, keep one such line. This replaces Claude Code's
  own line, which names no model: write this one, and only this one.

## Instruction files

- Agent instructions go in `AGENTS.md`, never `CLAUDE.md`: Claude Code,
  Codex, OpenCode and Antigravity CLI all read `AGENTS.md`.
- Update `AGENTS.md` only when a change introduces or invalidates durable
  instructions. Leave out feature summaries, temporary notes and what the
  code already makes clear. Keep commands and paths accurate.

## Skills

- Create, change, rename or split a skill with the `write-skill` skill,
  and check one with the `test-skill` skill. A repository's own skills
  live in `.agents/skills/<name>/`, where Codex, OpenCode and Antigravity
  CLI find them, linked from `.claude/skills/<name>` for Claude Code.
- A repository adapts one of Starling's skills to itself in
  `.agents/policy/<skill>.md`, which that skill reads, never by copying
  or editing the skill.
- After Starling is installed or updated, the `adopt-starling` skill
  checks what it replaces among the repository's own skills, rules and
  hooks. Use it rather than comparing them by hand.

<!-- END STARLING SHARED RULES -->

`README.md` explains how to use Starling, and `docs/design.md` what was
decided and why. Read `docs/design.md` before changing how Starling works.
When a decision changes, update it in the same change. Planned work and open
questions are GitHub issues.

This repository is public, and most repositories that use it are private.
Never name, quote or describe a private repository here: not in files,
tests, commit messages, pull requests or issues. Use neutral examples.

- `.starling/` is the payload: exactly what a repository receives on install.
  Here it is the source, so the shared rule against editing it does not
  apply.
- Every skill in `.starling/skills/` is linked from `.claude/skills/<name>`
  and `.agents/skills/<name>`, as the installer links it elsewhere, so this
  repository uses its own skills. A test checks the links.
- `.opencode/plugins/starling/` is a copy of
  `.starling/opencode/plugins/starling/`, as the installer writes it, so
  that this repository runs its own plugin. Edit the source and copy it
  over; a test checks that they match.
- Write and change skills with the `write-skill` skill: its
  `references/rules.md` holds the rules for skills, and the lint of the
  `test-skill` skill checks the mechanical ones, also in `sh tests/run`.
- Scripts use only POSIX `sh`, POSIX `awk` and git, and no temporary files.
  Only `.starling/bin/forge` knows the forge and its tools; everything else
  calls it.
- Run the tests with `sh tests/run`.

## Releases

`install` and `.starling/bin/update` install the newest `vX.Y.Z` tag, so a
change reaches other repositories only once it is tagged. Tag `main` after
merging what a release should contain; tags are the maintainer's call. A
repository moves to it with `.starling/bin/update`, or to a given version
with `.starling/bin/update vX.Y.Z`.

## Evals

Each skill has eval cases in `evals/<skill>/`, run by `claude plugin eval`.
`.claude-plugin/plugin.json` exists only so that the eval runner loads
`.starling/skills` as a plugin. Run a skill's evals after changing it, and
every skill's "does-not-use-the-skill" cases after changing any skill's
description, because descriptions compete. The `test-skill` skill runs
them, after asking; by hand:

```sh
claude plugin eval . --tag commit-changes -j 3 --scaffold \
  --allow-tools Bash Read Write Edit Glob Grep Skill --ablation none \
  --trust-plugin --no-publish --model sonnet --judge-model sonnet \
  --max-cost-usd 10
```

- `--model sonnet` runs the cases on a smaller model than a session usually
  has: it costs less, and a skill that only the strongest model can follow
  is not finished. `--model haiku` is a harder pass still, at about a cent
  a run: read its failures for gaps in a skill's wording, but it also
  answers some requests without loading any skill, so it is not the gate.
- The runner reports the cost at API prices. On Sonnet: about $3 for the
  eight `adopt-starling` cases at three runs each, and about $8 for every
  skill's "does-not-use-the-skill" cases (`--case '*-skip-*'`). Pilot a new
  or changed case with `--case <name> --runs 1`.
- The runner turns off git hooks and graders cannot run commands, so cases
  grade what git writes itself: `.git/logs/HEAD` and `.git/COMMIT_EDITMSG`.
- On macOS, the runner's sandbox cannot use Apple's `/usr/bin/git`, which
  forwards to the Command Line Tools; install another git, e.g. Homebrew's.
