# Development Guide

## Build/Test/Lint Commands

- **Documentation dev server**: `mise docs:dev` or `aube run docs:dev`
- **Build documentation**: `mise docs:build` or `aube run docs:build`
- **Generate docs**: `mise docs:generate`
- **Preview built docs**: `aube run docs:preview`
- **Check health**: `mise doctor project` (repository and machine diagnostics)
- **Check repository invariants**: `mise run check` (CI-suitable `check:*` tasks)

## Architecture & Structure

- **Chezmoi-managed dotfiles**: All configs in `home/` directory with `dot_`
prefix
- **VitePress documentation**: `docs/` directory with auto-generated content
- **Mise tasks**: `mise/` directory for automation and build tasks
- **Package managers**: Mise (primary), Homebrew, Nix for different use
cases
- **Profile-based config**: Uses `DOTFILES_PROFILE` for personal or work
environments
- **Target platforms**: `macos-arm64`, `linux-x64`, `linux-arm64`; other
platforms are unsupported
- **Modular bash**: `home/dot_bashrc.d/NN-name.sh` numbered 10-90 for load
order

## Mise Configuration

This repository uses Mise as the primary package and environment manager. There are two distinct Mise configurations to avoid confusion:

### Local Mise Configuration (Project)

- **Location**: `mise.toml` in the repository root
- **Purpose**: Manages tools and tasks specific to this dotfiles project
- **Tasks**: Documentation generation, build tasks
- **Terminology**: Referred to as "local" mise config

### Global Mise Configuration (System)

- **Location**: `home/dot_config/mise/config.toml` (Chezmoi source directory)
- **Purpose**: Manages user-wide tools and environments
- **Tools**: Extensive list of CLI tools, editors, and utilities
- **Terminology**: Referred to as "global" mise config

 See [Mise](docs/tools/mise.md) for more details.

## Tool Documentation References

For detailed documentation on configured tools, see:

- [Tools Index](docs/tools/index.md): Overview of all tools and apps
- [Bash](docs/bash.md): Shell configuration and aliases
- [Git](docs/tools/git.md): Version control setup
- [Neovim](docs/tools/nvim.md): Editor configuration and plugins
- [Zk](docs/tools/zk.md): Note-taking setup and integration

## Dotfiles Repository Structure

- **Chezmoi Source Directory**: `home/` contains all typical configuration
files.
- **Chezmoi Target Directory**: Files are applied to `$HOME` by Chezmoi

**Important**: When discussing changes to configuration files, always refer to
the Chezmoi source directory (`home/`) rather than the target locations in
`$HOME`. This repository is the source for dotfiles managed by Chezmoi.

Any change under `home/` goes through the `chezmoi-sync` skill.

## Code Style & Conventions

- **Bash scripts**: 4-space indentation, `shfmt` formatting, snake_case
functions
- **Chezmoi files**: Use `dot_` prefix, `private_dot_config/` for sensitive
configs
- **Git commits**: Conventional commits format: `<type>: <description>` (fix,
feat, build, chore, ci, docs, style, refactor, perf, test)
- **Commit messages**: Max 72 characters, imperative mood, detailed body when
needed
- **Commit trailers**: NEVER add a `Co-Authored-By` line to commit messages
- **Python code**: Type hints everywhere, pathlib for paths, sphinx-style
docstrings
- **File organization**: Numeric prefixes for load order, template-driven
configuration
