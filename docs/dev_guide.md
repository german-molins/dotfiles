# Development Guide

## Documentation

JS stack used to build this static site:

- Runtime: [Bun](https://bun.com/)
- Package manager: [Aube](https://aube.en.dev/)
- Framework: [VitePress](https://vitepress.dev/)

## Checks

`mise run check` runs the `check:*` tasks, which check repository invariants:
the shell startup load order, commit authorship, that the global `mise.lock`
pins every declared tool and skill (offline `mise lock --check --global`) and
freshness of the generated global task docs.

The `Check` GitHub workflow runs them weekly, and on demand from the Actions
tab. It runs with `MISE_ENV=ci`, which adds chezmoi from `mise.ci.toml`, and
`MISE_LOCKED=1`, so every tool is installed from a checksummed lockfile entry.
chezmoi renders only `~/.config/mise`, without running scripts, for the checks
that need the global mise config and chezmoi data. The workflow only has read access to the repository and uses no secrets.

## Docs deployment

The `Deploy VitePress site to Pages` GitHub workflow builds and deploys the
docs weekly, and on demand from the Actions tab. The deploy job only runs after
a successful build, so a failing build leaves the last deployed site online.

## Devpod

A typical end-to-end testing or debugging command can look like

```sh
devpod up . --dotfiles-script-env-file ~/.dotfiles.env --reset --dotfiles-script-env DOTFILES_APPLY=false,DOTFILES_GIT_BRANCH=dev
```
