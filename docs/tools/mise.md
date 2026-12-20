# Mise

[Mise](https://mise.jdx.dev/) is the primary package and environment manager
used in this dotfiles repository.

## Overview

Mise features and advantages:

- Lightweight installation and faster bootstrapping
- Cross-platform compatibility
- Integrated task management
- Environment variable management
- Project-specific configurations
- Reduced disk space usage compared to Nix-based solutions

## Configuration

Mise has been configured with some specific settings:

- Experimental features are enabled
- Lockfile is used to track exact versions
- Downloaded files are kept after installation
- Idiomatic version files are disabled (like ~/.python-version)
- Tool versions unused for 3 months are forgotten by `mise prune`

## Shell Integration

Mise is integrated with the shell through activation and completion hooks.

For activation performance optimizations during Bash startup, see [Startup
Caching](../bash.md#startup-caching).

## Shell Aliases

Mise manages shell-independent aliases

## Environment Variables

Mise handles environment variables, which centralizes the management of the
shell environment.

## Environments

No global environments are defined: every global tool lives in the base
config. Projects may still activate their own with `MISE_ENV`.

## Lazy Tools

Some global tools are declared with `lazy = true` (mise
[lazy tools](https://mise.jdx.dev/dev-tools/shims.html#lazy-tools)). The
motivation is a **fast fresh machine**: `chezmoi init --apply` runs a bare
`mise install`, which skips lazy tools, so a new machine only downloads the
tools its shell, apply scripts and daily workflow need. A side effect is
per-machine relevance: a machine only gets the rarely used tools it actually
calls.

A lazy tool installs the first time one of its commands is called, from any
context where the mise shims directory is on `PATH`: activated shells, chezmoi
run scripts and `install.sh` (see `mise-shellenv`), `mise x` and `mise run`.
After that it behaves like any other installed tool.

A lazy tool that was never called stays uninstalled:

- A bare `mise upgrade` (`mise:update`, `update`) upgrades lazy tools that are
  already installed and skips the rest (since mise 2026.10.11), so
  `mise outdated` lists them as `[MISSING] (lazy)`. Naming the tool
  (`mise upgrade <tool>`) installs it.
- `mise install --include-lazy` provisions everything at once, and from then
  on every upgrade covers them. `mise run mise:update --include-lazy` does it
  before upgrading, and the `update-packages` skill offers it when lazy tools
  are missing.
- `mise ls --missing` lists them marked `(lazy)` instead of `(missing)`, which
  the `tools-installed` project check ignores. A lazy tool without a shim shows
  as `(missing)` and fails the check; `mise reshim` fixes it.

### Criteria

A tool is lazy unless it falls into one of these groups:

- **Shell startup**: evaluated by `~/.bashrc.d` (usage, fnox, aube, zoxide,
  atuin, zellij, carapace); it would install on the first shell anyway.
- **Apply and update pipeline**: called by chezmoi run scripts, `install.sh` or
  `update` subtasks (neovim, yazi, upt, nono, pitchfork, pi, npm:skills, jq,
  jj, tree-sitter).
- **Backend providers**: runtimes other backends install through (node, python,
  uv, rust, cargo-binstall, mr-boxington).
- **System command overrides**: they shadow `/usr/bin` names used by any script
  (coreutils, conda:grep, conda:sed, cargo:findutils,
  conda:tzdata). cargo:diffutils installs a single `diffutils` multicall binary,
  not `diff` or `cmp`, so it shadows nothing.
- **Core daily or config dependencies**: bat (`PAGER`), fd, fzf, ripgrep, gh,
  lazygit, sd, yq, claude.
- **Indirect callers**: cosign (aqua verification), age (fnox keys), gh-dash and
  gh-stack (`gh` runs them through symlinks to their mise shims).
- **Agent skill providers**: packslip tools whose skills a bare `mise install`
  must fetch (worktrunk); see [Agent Skills](#agent-skills).

Registry shorthands get their shims from registry `bins` metadata. Explicit
backends (`aqua:`, `github:`, `cargo:`, `npm:`, `pypi:`, `conda:`) must list
their commands in `lazy_bins`; otherwise mise only warns and creates no shim:

```toml
"cargo:tlrc" = { version = "latest", lazy = true, lazy_bins = ["tldr"] }
```

Run `mise reshim` after editing lazy declarations and check it prints no
`invalid lazy shim declaration` warning.

## Automatic Tool Updates

mise can upgrade global tools on its own before they run
([automatic tool updates](https://mise.jdx.dev/dev-tools/#automatic-tool-updates),
`auto_update`, or `tool_update.global_auto` for every global tool, which
since 2026.10.7 also runs in the background from an activated shell). We do not
use either: tool versions are versioned in the chezmoi source and changed only
through `update` and the `update-packages` skill, so silent upgrades would
drift machines away from the committed config.

`mise:update` runs `mise upgrade --global`, so it only touches the global
config's tools even when run inside a project that pins its own versions.

## Agent Skills

mise manages three kinds of [agent skills](https://mise.jdx.dev/dev-tools/packslip-resources.html#skills):

- **Tool skills**: tools installed with the
  [packslip backend](https://mise.jdx.dev/dev-tools/backends/packslip.html)
  declare skills in their signed release manifest; mise fetches them into each
  version's install directory.
- **Declared skills** (experimental, mise 2026.12.3): a `[skills.<name>]`
  table names a skill directory in a GitHub repository. `mise install`
  fetches it into `~/.local/share/mise/skills/`, one directory per commit,
  `mise.lock` pins its commit and a blake3 checksum of its files, and
  `mise upgrade` moves it to the newest commit of its branch.
- **Built-in skill**: the mise binary ships a `mise` skill
  with its usage guide and every docs page as Markdown, matching the running
  version, in `~/.local/share/mise/builtin-skills/mise`. It is part of this
  setup's skill set but is not declared: there is no `[skills]` table or lock
  entry for it, it moves with `mise self-update`, and the only control is the
  `skills.builtin` setting (default `true`) to opt out.
  Claude Code rarely loads it unprompted, even though its full description
  reaches the model (~130 tokens of a 9.9k skill listing, so nothing is
  truncated). Six headless plan-mode sessions in two mise projects (three
  explicit mise prompts, three implicit ones such as running tests or
  starting the dev database) invoked it 0/6 times. With a nudge in the global `AGENTS.md` ("In a project with
  `mise.toml`, load the `mise` skill before ...") it was 4/6: every
  explicit prompt, and one of three implicit ones; a Node version bump in
  `mise.toml` still skipped it. With the skill, a plan to add a tool used
  `mise use` instead of hand-editing `[tools]`. The test harness is
  `.run/mise-skill-test/` (local, untracked); re-run it when a mise release
  changes the skill.

```toml
[skills.hunk-review]
source = "github:modem-dev/hunk"
path = ".agents/skills/hunk-review"  # skills/<name> when omitted
# ref = "main"                       # branch, tag or commit; default branch when omitted
```

`mise skills ls` lists all three kinds. The `skills:sync` task links them into
both agent skill directories, pruning links to skills no longer declared:

```sh
mise -C "$HOME" skills sync --dir "$HOME/.agents/skills" --prune
mise -C "$HOME" skills sync --dir "$HOME/.claude/skills" --prune
```

`~/.agents/skills` is read by Codex, Amp, Cursor, opencode, pi and the other
"universal" agents; Claude Code only reads `~/.claude/skills`. mise links into
one directory per run ([multi-directory linking](https://github.com/jdx/mise/discussions/16419)
was left out of the release), hence the loop.

- **Fresh machines**: `run_onchange_after_10-install-mise-packages.sh` runs
  `mise install --locked` and `mise run skills:sync` whenever `mise.lock`
  changes. Locked skills download without GitHub API calls, so they install
  before `gh auth login` too.
- **Adding a skill**: mise has no `use` for skills. Add the table to
  `home/dot_config/mise/config.toml`, `chezmoi apply` it, run `mise install`
  from `$HOME` (it fetches the skill and writes its lock entry, since `locked`
  is off) and `chezmoi add ~/.config/mise/mise.lock`. `mise install --locked`
  fails for a declared skill without a lock entry, and so does
  `check:global-lock`.
- **Updates**: `mise:update` runs `mise upgrade --global`, which also upgrades
  declared skills (subject to `minimum_release_age`, 24 hours here), then
  `skills:sync` so links follow the new commit at once. `mise skills upgrade
  --dry-run` previews the moves.
- **Lifecycle**: links point at a commit directory, so a lock change from
  another machine re-points them on the next `chezmoi apply`, also backwards
  when a skill is pinned to an older commit.
- **Idempotency**: sync only replaces or prunes links it owns (pointing into
  mise's installs or skills directories); handwritten skills such as
  `scientific-calculator` are left alone and name clashes are reported as
  skipped.
- **Lockfile format**: a lock with skills is `lockfile_version = 6`, which
  mise before 2026.12.3 ignores entirely (tools included), so the bootstrap
  pin in `packages.yaml` must stay at 2026.12.3 or later.
- **Limitations**: the checksum is verified when fetching only, so local edits
  to a fetched skill go unnoticed; files are not marked executable (the
  `skill-creator` scripts run through `python -m`, so this is harmless);
  symlinks and submodules inside a skill are skipped.
- **No filtering**: sync links every skill of every active tool. Excluding one
  requires an allowlist on top of `mise skills ls --json`; not worth it yet.
- `skills.auto_sync` is not used: it keeps only one directory current
  (`skills.dir`, else `~/.agents/skills`), so `~/.claude/skills` would go
  stale. It also
  [keeps project links up to date](https://mise.jdx.dev/dev-tools/packslip-resources.html#keep-project-links-up-to-date),
  creating `.agents/skills` and a `.claude/skills` symlink in every project
  that lacks them.
- `skills sync --global` cannot be combined with `--dir`, hence `-C "$HOME"`.
- `~/.claude/skills` must stay a real directory, not a symlink to
  `~/.agents/skills`: Claude Code keeps its own `synced` and `.trash`
  directories there.

### Machine-local Skills

Skills that do not belong in the shared config, such as skills from a
private repository, go in the machine-local global config
`~/.config/mise/config.local.toml`, which chezmoi does not manage. `mise
install` pins them in `mise.local.lock`, reading private repositories with the
GitHub token, and `skills:sync` links them like the
others:

```toml
[skills.some-skill]
source = "github:some-org/private-skills"
```

Remove a hand-copied skill of the same name from `~/.claude/skills` first:
sync does not replace a real directory.

### Migrating from the skills CLI

`run_once_after_09-migrate-skills-to-mise.sh` runs once on machines that still
have `~/.agents/.skill-lock.json`: it deletes the `skills add` copy and the
`~/.claude/skills` link of every skill now declared in mise, then the lock
itself unless it lists skills mise does not declare. Script 10 then links the
mise copies.

### Declared Skills

| Skill | Source |
|-------|--------|
| `find-docs` | `github:upstash/context7` |
| `find-skills` | `github:vercel-labs/skills` |
| `herdr` | `github:herdrdev/herdr` |
| `hunk-review` | `github:modem-dev/hunk` |
| `playwright-cli` | `github:microsoft/playwright-cli` |
| `skill-creator` | `github:anthropics/skills` |

`hunk-review` is a pointer skill: it tells the agent to run `hunk skill show
hunk-review`, so the instructions always match the installed hunk. Upstream's
`packages/hunk/skills/hunk-review` is the copy bundled into the binary, and it
runs ahead of releases on `main`, so don't point the declared `path` at it.

Packslip tools in the global config that ship skills:

| Tool | Skills | Linked |
|------|--------|--------|
| aube | `aube` | ✓ |
| fnox | `fnox` | ✓ |
| mr-boxington | `mbx` | ✓ |
| pitchfork | `pitchfork` | ✓ |
| usage | `usage` | ✓ |
| worktrunk | `worktrunk`, `wt-switch-create` | ✓ |

## Tasks

### Integration with Usage

From [Usage documentation](https://usage.jdx.dev/cli/scripts),

> Scripts can be used with the Usage CLI to display help, powerful arg parsing,
> and autocompletion in any language.

Tasks that specify their CLI with Usage don't need to have the `usage` runtime
(or shebang `#!/bin/usr/env -S usage bash` for file tasks) for arg parsing,
completion and tasks docs generation to work, since `mise` already integrates
`usage`. This is convenient to prevent syntax highlighting, since the `usage`
shebang breaks it. However, it is necessary for standalone Usage scripts not
managed by `mise` directly as tasks.

## Project Diagnostics

The repository's health checks are declared as `[doctor.checks.<name>]` in the
local `mise.toml` and run with
[`mise doctor project`](https://mise.jdx.dev/configuration/project-diagnostics.html):

```sh
mise doctor project
mise doctor project --json
```

- **Repository**: `commit-authors`, `git-user-email`, [`beads`](beads.md), `task-docs-fresh`
- **Machine**: `chezmoi`, `mise`, `tools-installed`, `nvim`, `fnox`, `gh-auth`,
  `nix`

Machine checks live in the local config rather than the global one on purpose:
global checks would run in every project's `mise doctor project`.

Check output is discarded, so a failure only shows its description and hint.
Run the check's command directly to see why it failed.

## Daemons

Projects declare their dev stack in `[daemons]` and run it with
[`mise daemons`](https://mise.jdx.dev/daemons.html#declare-a-daemon), which
drives [Pitchfork](../global_services.md) under the hood. Each git worktree gets
its own isolated set of daemons.

- **Ports**: declare a base port; the primary checkout uses it and every other
  worktree gets a fixed per-worktree offset
  ([ports across git worktrees](https://mise.jdx.dev/daemons.html#ports-across-git-worktrees)).
  Never hardcode ports elsewhere; `mise daemons urls` shows the current ones.
- **Registration**: every checkout is registered as a pitchfork namespace,
  in `~/.config/pitchfork/registry.toml` since pitchfork 2.39, or in
  `config.toml` (next to the user services) when the project pins an older
  pitchfork. See [Shared with Mise Daemons](../global_services.md#shared-with-mise-daemons)
  for why chezmoi still manages `config.toml` with a modify template and how
  entries of deleted worktrees get cleaned up.
- **Global daemons**: `[daemons]` in the global config
  [join every project's set](https://mise.jdx.dev/daemons.html#configuration-inheritance)
  and can't run outside a project, so user-level services stay in pitchfork.
- **Supervisor at login**: here `pitchfork boot enable`
  (`run_onchange_after_15-enable-pitchfork-boot.sh.tmpl`) keeps the supervisor
  available
  ([keep the supervisor available at login](https://mise.jdx.dev/daemons/development-stack.html#keep-the-supervisor-available-at-login)).

## Managing Multiple Versions of the Same Tool

Mise supports installing several versions of the same tool, with the latest
taking precedence in activation hooks. The binaries of hidden versions can be
accessed through `mise which` as shown in the example below:

```sh
$ mise which node --tool=node@23 --cd="$HOME"
/Users/user/.local/share/mise/installs/node/23.11.1/bin/node

$ mise which node --cd="$HOME"
/Users/user/.local/share/mise/installs/node/24.9.0/bin/node
```

Declare multiple installed versions of the same tool in
`~/.config/mise/config.toml`:

```toml
node = ["latest", "23"]
```

See all the installed versions (global declared and per-project):

```sh
: mise list|rg node
node                              19.9.0
node                              20.13.1
node                              22.19.0
node                              23.11.1                 ~/.config/mise/config.toml         23
node                              24.6.0
node                              24.7.0
node                              24.9.0                  ~/.config/mise/config.toml         latest
```

or

```sh
: mise tool node
Backend:            core:node
Installed Versions: 19.9.0 20.13.1 22.19.0 23.11.1 24.6.0 24.7.0 24.9.0
Active Version:     24.9.0
Requested Version:  latest
Config Source:      ~/.config/mise/config.toml
Tool Options:       [none]
```

## Troubleshooting

If installed tools that should be in `PATH` can't be correctly resolved,
sometimes a re-shim is in order,

```sh
mise reshim nvim
```

or an incorrect version is installed and the tool needs to be re-installed,

```sh
mise uninstall --all nvim && mise install nvim
```
