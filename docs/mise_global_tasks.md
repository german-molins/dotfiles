## `aube:clean`

- **Usage:** `aube:clean`

Prune unreferenced packages from the aube store

## `bash:bench`

- **Usage:** `bash:bench`

Benchmark interactive bash startup in the current directory with hyperfine

## `bash:profile`

- **Usage:** `bash:profile`

Profile bash startup in the current directory and print the timing report

## `brew:clean`

- **Usage:** `brew:clean`

Clean up Homebrew packages and caches

## `brew:self-update`

- **Usage:** `brew:self-update`

Update Homebrew

## `brew:update`

- **Usage:** `brew:update`

Update Homebrew global packages

## `chezmoi:update`

- **Usage:** `chezmoi:update`

Update Chezmoi

## `clean`

- Depends: mise:clean, nix:clean, brew:clean, docker:clean, aube:clean, mbx:clean, nvim:clean

- **Usage:** `clean`

Clean up system packages and caches

## `devbox:self-update`

- **Usage:** `devbox:self-update`

Update Devbox

## `docker:clean`

- **Usage:** `docker:clean`

Clean up Docker containers, images, networks and build cache

## `herdr:integrations`

- **Usage:** `herdr:integrations`

Install outdated (or the given) herdr agent integrations and normalize Claude hook paths

## `herdr:update`

- **Usage:** `herdr:update`
- **Aliases:** `herdr:up`

Update Herdr plugins

## `mbx:clean`

- **Usage:** `mbx:clean`

Evict mr-boxington cache down to its configured budget

## `mise:clean`

- **Usage:** `mise:clean`

Clean Mise cache

## `mise:update`

Update Mise global packages and plugins


- **Usage:** `mise:update [--include-lazy]`
- **Aliases:** `mise:up`

### Flags
- **`--include-lazy`** — First install lazy tools never installed on this machine, so they are upgraded from now on

## `nerd-fonts:list`

- **Usage:** `nerd-fonts:list`

List installed Nerd Fonts

## `nix:clean`

- **Usage:** `nix:clean`

Clean up Nix packages and garbage collection

## `nono:update`

- **Usage:** `nono:update`
- **Aliases:** `nono:up`

Update nono packs

## `nvim:clean`

- **Usage:** `nvim:clean`

Clean Neovim plugins

## `nvim:install`

- **Usage:** `nvim:install`
- **Aliases:** `nvim:i`

Install Neovim plugins at lazy-lock.json commits

## `nvim:reinstall`

- **Usage:** `nvim:reinstall`

Reinstall Neovim plugins

## `nvim:sync`

- **Usage:** `nvim:sync`

Sync Neovim plugins

## `nvim:update`

- **Usage:** `nvim:update`
- **Aliases:** `nvim:up`

Update Neovim plugins

## `pi:update`

- **Usage:** `pi:update`
- **Aliases:** `pi:up`

## `python:init`

- **Usage:** `python:init`

Initialize a Python project with uv and pytest

## `python:scaffold`

- **Usage:** `python:scaffold`

Scaffold a Python project with uv and pytest

## `python:tasks-add`

- **Usage:** `python:tasks-add`

Add default tasks for a Python project with uv and pytest

## `random-hex`

- **Usage:** `random-hex`
- **Aliases:** `rhex`

Generate a 32-bit random hex number

## `scaffold`

Scaffold a project


- **Usage:** `scaffold [--commit] <project>`

### Arguments
- **`<project>`** — Project type

  **Choices:** `python`

### Flags
- **`--commit`** — Commit changes after scaffolding

## `self-update`

- Depends: devbox:self-update, brew:self-update

- **Usage:** `self-update`

## `skills:sync`

- **Usage:** `skills:sync`

Link mise skills into the agent skill directories

## `stale`

List running processes of mise tools on an older version than their current one


- **Usage:** `stale [--json]`

### Flags
- **`--json`** — Print the processes as JSON

## `update`

- Depends: chezmoi:update, mise:update, yazi:update, nvim:update, pi:update, nono:update, herdr:update, brew:update, upt:update

- **Usage:** `update`

Update all tools and packages

## `upt`

Install system packages with upt


- **Usage:** `upt [cmd]…`

### Arguments
- **`[cmd]…`** — Command to run with upt

  **Default:** ``

## `upt:update`

- **Usage:** `upt:update`

Update system packages

## `yazi:install`

- **Usage:** `yazi:install`
- **Aliases:** `yazi:i`

Install Yazi packages

## `yazi:update`

- **Usage:** `yazi:update`
- **Aliases:** `yazi:up`

Update Yazi packages

## `zippdf`

- **Usage:** `zippdf`

Compress PDF files in the current directory recursively
