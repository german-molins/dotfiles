# Changelog Review

Runs before the update so the user decides on breaking changes, needed
adaptations and new features while nothing is installed yet. All commands here
are read-only.

## Inventory

List pending upgrades per scope, from `$HOME` unless noted, keeping only the
selected scopes and packages:

| Scope | Command | Reviewed |
|-------|---------|----------|
| mise tools | `mise outdated --json` | yes |
| chezmoi | `chezmoi --version` vs `gh release view -R twpayne/chezmoi --json tagName` | yes |
| pi extensions | `pi list`, then installed `package.json` version vs `npm view <pkg> version` | yes |
| nono | `nono update --dry-run` | yes |
| mise bootstrap | `mise bootstrap packages status` | no, list only |
| declared skills | `mise skills upgrade --global --dry-run` | yes, see Skills |
| apt | `apt list --upgradable` | no, list only |
| yazi, nvim | none: commit-tracked, no releases | no |

`mise outdated` honors `minimum_release_age`, so it lists only eligible
releases. Mark tools and skills declared only in
`~/.config/mise/config.local.toml` as **local**: list them, never review them,
since nothing in the repo integrates with them.

## mise itself

Reviewed in the mise cycle, before the inventory below, by one reviewer of its
own. The jump runs from `mise --version` to the newest release published at
least `minimum_release_age` (24h) ago: `gh release list -R jdx/mise
--exclude-pre-releases --json tagName,publishedAt`, ignoring `vfox-*` tags.

Read the notes of every release in the jump. They are curated prose, so read
them rather than grep for a fixed format; registry changes sit under a
`Registry` heading or in `Registry:` bullets. Report:

- **Update process**: changes to the lockfile, backends, `outdated`,
  `upgrade`, `lock`, `minimum_release_age` or config, and their impact on this
  repo (`mise.lock`, `--locked` installs, `lockfile_platforms`, tasks).
- **Our tools**: backend moves and new aliases for tools declared in
  `home/dot_config/mise/config.toml`, with the command needed (e.g. `mise
  backends switch`).
- **New registry tools**: every one, none filtered, each with the
  `description` of `registry/<tool>.toml` at the new tag (`gh api
  'repos/jdx/mise/contents/registry/<tool>.toml?ref=<tag>' --jq .content |
  base64 -d`). Aliases and backend moves of existing tools are not new.
- **New aqua packages**: listed separately; they are installable as
  `aqua:owner/repo`.

Decide them as in Decisions, in a round of their own; new tools to try are
follow-ups.

## Skills

Declared skills have no releases: each upgrade moves a skill from the commit
in its `[[skills.<name>]]` entry in `home/dot_config/mise/mise.lock` to a newer
commit of its branch. A skill is instructions agents follow, so review every
pending move in full, in one reviewer of its own. Read the diff of the
skill's `path` only, from a blobless clone in the scratchpad (the compare API
truncates at 300 files):

```sh
git clone -q --filter=blob:none --no-checkout https://github.com/<owner>/<repo>.git "$SCRATCH/<repo>"
git -C "$SCRATCH/<repo>" diff <old> <new> -- <path>
```

Report:

- **Behavior**: changed triggers (`description`), workflows, defaults, or
  instructions that conflict with this repo's AGENTS.md or skills.
- **New commands**: anything the skill now tells an agent to run, install,
  fetch or send; flag any that touch credentials, the network or files outside
  the project.
- **Requirements**: new CLIs, versions or tools the skill expects, and
  whether `home/dot_config/mise/config.toml` provides them.
- **Notable features**: new capabilities worth knowing, 1 line each.

A move whose diff of `path` is empty changes nothing for agents; list it as
such. Holds pin the skill with `ref = "<old commit>"` in its `[skills]` table.

## Triage

Classify each reviewed upgrade by its semver jump and by its integration in the
repo (config files under `home/`, mise tasks, wrappers, aliases, templates,
skills, docs):

- **Full review**: minor or major jumps (a 0.x minor counts as major), and
  patch jumps of integrated tools. Read every release in the jump: breaking
  changes, deprecations, impact on each integration point, notable features.
- **Skim**: patch jumps of tools with no integration point. Every release in
  the jump, breaking changes, deprecations and security fixes only. Batch all
  of them into a single reviewer.

## Reviewers

Spawn at most 6 parallel subagents, grouping full-review tools by domain (e.g.
AI CLIs, language toolchains, git and review tools, one tool family). Each
gets this prompt, filled in:

```text
Review upstream changelogs for pending upgrades in the chezmoi dotfiles repo
at <repo> (source dir `home/`; global mise config
home/dot_config/mise/config.toml; the `backend` field in
home/dot_config/mise/mise.lock names each tool's upstream). READ-ONLY: do not
install, upgrade, edit or commit anything.

Tools: <tool: from → to, depth>

1. Read the release notes of EVERY version in each jump (`gh release view`,
   or CHANGELOG.md via `gh api`).
2. Grep `home/`, `mise/`, `mise.toml`, `.claude/`, `docs/` for every
   integration point of each tool.
3. Cross-reference: what breaks or needs adapting, and which new features
   matter given how the repo uses the tool.

Per tool, under 200 words:
### <tool> <from>→<to>
- Integration points:
- Breaking/deprecations: (with the version that introduced each)
- Adaptation needed in repo: (none | concrete change + file)
- Post-upgrade actions: (none | commands, e.g. daemon restarts)
- Notable new features: (none | 1 line each, why relevant here)
- Sources:
Flag uncertainty explicitly.
```

Spot-check any reviewer claim that drives a decision (an adaptation, a hold,
a feature to adopt) against its source before presenting it.

## Decisions

Present one table, one row per upgrade: jump, breaking or behavior changes,
adaptation needed, post-upgrade actions, notable features. List local and
list-only scopes below it. Then ask in one round:

- **Holds**: upgrades not to take now. Pin each in `config.toml` to its
  current version, with a short comment, in its own commit before the update.
  Unpinning becomes a follow-up.
- **Adaptations**: confirm each; they are applied after the update and folded
  into their scope's commit.
- **Post-upgrade actions**: which to run in Finish.
- **Follow-ups**: features to try, and unpins. Ask whether to track them,
  suggesting the issue tracker the project uses, and file nothing without the
  user's yes.

Keep the table: the delta review and the commit bodies build on it.

## Delta review

After the run, compare the newly locked versions with the table. Versions
past the reviewed ones (releases that became eligible during the run) get the
same triage and review for the missing releases only, before the scope is
committed. A new breaking change holds back that scope and goes to the user.
