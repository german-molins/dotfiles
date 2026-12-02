# Bash Configuration

[Bash](https://www.gnu.org/software/bash/) is the interactive shell used in this
dotfiles setup.

## Bash Startup Files

The bash configuration is organized as follows:

- `~/.bashrc`: Main bash configuration file
- `~/.bashrc.d/*.sh`: Modular bash configuration files
- `~/.profile`: Login shell profile

### Load order

`~/.bashrc` sources `~/.bashrc.d/*.sh` in glob order, so the `NN-` prefix of
each script sets its load order. Some scripts must load after others, e.g.
`82-carapace.sh` reads `CARAPACE_BUILTINS` from the mise `[env]` activated by
`17-mise.sh`. These dependencies are declared, by name without the prefix, in
`home/dot_bashrc.d/.load-order.toml` (dot-prefixed, so chezmoi does not deploy
it):

<<< @/../home/dot_bashrc.d/.load-order.toml

`mise run check:bashrc-order` fails when a script loads before a dependency,
when a script has no entry, or when an entry names a missing script. Run it
after adding or renumbering a script; a new script needs an entry, even an
empty one.

## Non-Interactive Short-Circuit

`~/.bashrc` aborts on its first line for non-interactive shells, so **none** of
`~/.bashrc.d/*.sh` runs.

### Interactive vs non-interactive

These describe whether the shell reads commands from a prompt, independently of
whether it sources `~/.bashrc`:

- **Interactive** — a prompt you type at (`$-` contains `i`). E.g. `ssh host`
  with no command.
- **Non-interactive** — handed a one-off command and exits (no `i`). E.g.
  `ssh host '<cmd>'`, or the remote shells that `rsync`/`scp` spawn.

The guard keys off this property (`$-`), not off whether `~/.bashrc` was
sourced.

### The sshd abnormality

Normally a non-interactive bash does **not** read `~/.bashrc` at all. The
exception: when bash detects it was started by `sshd` it sources `~/.bashrc`
*even though it is non-interactive* (a compile-time feature enabled in
practically every build). So `rsync`/`scp`/`ssh host '<cmd>'` are
non-interactive — line editing is off, so `bind` warns — yet they abnormally
run `~/.bashrc`. Any stdout written during that sourcing corrupts the program's
stream; Atuin's init emitting a `bind` warning broke `rsync`:

```text
$ rsync -av some_file.txt remote-dotfiles-host:/home/user/dir
.bashrc.d/30-atuin.sh: line 747: bind: warning: line editing not enabled
protocol version mismatch -- is your shell clean?
```

The guard keeps the stream clean and makes these one-off shells start instantly.

### Limitation

Skipping `~/.bashrc.d/` means tooling activated there (`mise`, `nix`,
`homebrew`) is unavailable to non-interactive remote commands, so
`ssh host 'mise-managed-tool …'` won't find those tools. Anything that must
survive into non-interactive sessions belongs in `~/.profile` /
`~/.profile.d/*.sh`; interactive-only setup stays in `~/.bashrc.d/`.

This is an acceptable trade-off because the common non-interactive path
(`rsync`/`scp`) is pure file transfer and needs no tooling. If the limitation
ever becomes a blocker — e.g. you routinely run `ssh host '<managed-tool> …'` —
drop the top-of-file guard and instead gate only the offenders per-script (the
`bind` calls in `30-atuin.sh`, the bare `where` at the end of `~/.bashrc`).
Tooling then loads non-interactively, at the cost of full startup on every
remote command and ongoing vigilance against new stdout offenders.

### chezmoi run scripts: re-establish PATH yourself

The same short-circuit hits chezmoi's `run_*` scripts under
`home/.chezmoiscripts/`: they execute as non-interactive shells and **never**
source `~/.bashrc.d/`, so tools installed by the bootstrap (`mise`, `brew`,
`nix`) are not on `PATH` just because the interactive config would put them
there. A script that calls such a tool without first putting it on `PATH` dies
with `command not found` — even though the tool is installed.

Each run script must therefore re-establish `PATH` itself, at the top, before
invoking the tool. To keep this uniform and in one place, the setup lives in
shared `.chezmoitemplates` partials, included with
<span v-pre>`{{ template "<name>" . }}`</span>:

- **`mise-shellenv`** — prepends `~/.local/bin` (the mise entry binary) and the
  mise shims dir. Include it in any script that calls `mise` directly, or a
  mise-managed tool directly (e.g. `pitchfork`). Note `mise run <task>` already
  exposes that task's managed tools, so for `mise run …` only the `mise` binary
  itself needs to be reachable.
- **`nix-profile`** — sources the OS-correct nix profile (macOS multi-user
  daemon vs Linux single-user), guarded so it is a no-op when nix is absent
  (safe under `set -e`).
- **`brew-shellenv`** — `eval`s `brew shellenv` for the OS/arch-correct prefix.

The interactive `~/.bashrc.d/` files (`10-nix`, `17-mise`, `08-homebrew`) use the
same partials, so interactive and non-interactive setup share one source of
truth. After installing a new bootstrap tool, add a partial for it and include
it in both the relevant run script and its `~/.bashrc.d/` file.

## Startup Caching

Shell startup caching is delegated to the tools themselves. Mise provides
built-in environment caching via `mise activate bash`, which caches environment
resolution at the module level and is the main lever for startup time, since
mise activation dominates the profile. See
[mise#7761](https://github.com/jdx/mise/pull/7761) for details.

A previous custom `_evalcache` helper cached the init/completion output of other
tools (zoxide, usage, zellij, carapace, Homebrew completion) to
`~/.cache/dotfiles/bash/`. It has been removed: those commands are single binary
invocations that generate their scripts in single-digit milliseconds, mise (the
actual startup bottleneck) now handles its own caching, and the helper had no
dependency-based invalidation, so its cache went stale silently on tool
upgrades.

## Lazy Loading

Shell startup should stay as fast as possible: every `~/.bashrc.d/` file runs
on every new shell, while most tools are used in only a few of them. Load
eagerly only what has to act before the first command, such as:

- environment activation and prompt hooks (`mise activate`, `fnox activate`),
  which must run on every prompt;
- integrations that watch or rebind the shell (zoxide records every directory
  change, atuin binds keys).

Anything else that only wraps a command, typically a `tool init bash` that
defines a shell function, is loaded on first use with a self-replacing stub:

```bash
wt() {
    unset -f wt
    eval "$(command wt config shell init bash)"
    wt "$@"
}
```

The stub removes itself, evals the real integration (which defines its own
`wt` function), and re-runs the call through it. Startup pays nothing, the
first call pays the init once, and later calls go straight to the real
function. `command` skips the stub to reach the binary, and `unset -f` comes
first so a missing binary fails with "command not found" instead of
recursing. `26-worktrunk.sh` is the reference instance.

Completions don't block this: carapace completes the command until the first
call, and the integration's own completion takes over once loaded. Check that
`complete -p <tool>` shows a completer before relying on that for a new tool.
Measure each candidate with `mise run bash:profile` and `mise run bash:bench`
([Startup Profiling](#startup-profiling)) before and after.

## Shell completions

Completions come from several independent mechanisms, deliberately kept from
overlapping:

- **Distro `bash-completion` (Linux)** — the system framework at
`/usr/share/bash-completion`, loaded once via `/etc/bash_completion`. It
provides the lazy `complete -D` loader plus a large bundled library (~900
command definitions).
- **Homebrew `bash-completion@2` (macOS only)** — macOS ships no system
framework, so brew's is the engine there. Sourced from `08-homebrew.sh` and
installed only on macOS (see `[bootstrap.packages]`).
- **carapace** — registers its own completions (`82-carapace.sh`), loaded after
Homebrew so it wins for any command it also covers. Its spec library spans
1000+ commands. `CARAPACE_EXCLUDES=mise,cd`, set only while generating the
snippet, keeps mise's own usage-generated completion instead of carapace's
hand-written one (a self-named mise wrapper can't scope it, since mise refuses
wrappers that delegate to themselves), and keeps zoxide's interactive `cd`
completion from `25-zoxide.sh`, which carapace's builtin completers would
otherwise replace. `CARAPACE_BUILTINS=bash`  opts into
carapace's bash builtin completers and exports the shell's aliases, functions,
variables and jobs on each completion (~3.5 ms per Tab).
- **mise and packslip tools** — `mise` emits its own completion (`17-mise.sh`)
and, on every prompt, auto-registers completions for the packslip tools it
manages, reading each vendor's script lazily on first Tab and version-matching
it to the active version.

### Why Homebrew completion is macOS-only

The two `bash-completion` frameworks are the same software; at runtime they are
mutually exclusive — each self-guards on `BASH_COMPLETION_VERSINFO`, so the
first to load wins and the second is a no-op. Loading both is never wanted.

On Linux the distro framework already provides the loader and the bundled
library, lazily. Homebrew's `bash-completion@2` (v2) no longer ships that
bundled library at all; formulae that provide completions instead drop them as
eager files under `$HOMEBREW_PREFIX/etc/bash_completion.d`. Sourcing brew's
framework on Linux to pick those up would eagerly source ~150 files on every
shell start — the startup cost this setup exists to minimise — for completions
the distro framework and carapace already largely cover. So on Linux brew's
`bash-completion@2` is neither installed nor sourced; the sourcing in
`08-homebrew.sh` is gated to Darwin with chezmoi templating
(<span v-pre>`{{ if eq .chezmoi.os "darwin" }}`</span>), making the intent explicit rather than
relying on a path that happens to be absent.

On a minimal Linux distro that omits the system `bash-completion` package,
completions come only from mise, carapace and the Usage tools. Installing
brew's would not help — v2 carries no bundled library — so the fix there is to
install the distro's own `bash-completion` package.

### No per-tool completion hooks for auto-registered tools

Because mise auto-registers completions for its packslip tools, `usage`,
`fnox` and `aube` need no completion line in their `bashrc.d` files — mise
registers (and, being a per-prompt hook, would immediately override) them
regardless.
So the earlier `eval "$(usage --completions bash)"` and
`eval "$(fnox completion bash)"` lines were dropped as redundant. `aube`
followed once its packslip started declaring completions (check with
`mise completion bash --tool aube`), retiring `21-aube.sh`.

Two related lines are deliberately kept, because mise does *not* cover them:

- `19-fnox.sh` keeps `eval "$(fnox activate bash)"` — that is environment
  activation, not completion.
- `18-usage.sh` keeps `source <(usage generate completion-init bash)` — this
  registers a `complete -D` handler for standalone `usage`-shebang scripts on
  `PATH` (e.g. `~/.local/bin/pdftoepub`), a separate concern from the `usage`
  binary's own completion.

### Completion framework loads before `~/.bashrc.d/`

`~/.bashrc` sources the system framework (`/etc/bash_completion`) **before**
the `~/.bashrc.d/*.sh` loop, not after. Order matters because
`usage generate completion-init` (in `18-usage.sh`) installs its own
`complete -D` handler by *capturing the framework's existing `-D` loader and
chaining to it*: for any command it does not itself handle, it delegates to
whatever `-D` was registered when it ran. If the framework were sourced after
the loop, it would register its `-D` loader last and overwrite usage's, so
standalone `usage`-shebang scripts (e.g. `pdftoepub`) would never complete on
Linux. Loading the framework first lets `completion-init` chain onto the
distro's `_completion_loader` and both coexist.

On macOS there is no `/etc/bash_completion`; Homebrew's framework is sourced
from `08-homebrew.sh`, which already precedes `18-usage.sh` in the loop, so
the same chaining holds there without special ordering.

## Startup Profiling

Bash startup is instrumented so the time spent sourcing each
`~/.bashrc.d/*.sh` file can be measured, to identify bottlenecks. The
`profile_source` function in `~/.bashrc` times each sourced file when
`BASH_PROFILE_TIMING=1` is set.

### Usage

Profile startup and print the report in one step:

```bash
mise run bash:profile
```

This runs a login shell with `BASH_PROFILE_TIMING=1` set, in the current
directory, captures the timing log, and prints the report below in one step.
Run it from inside a project directory to measure startup as experienced
there — `mise` resolves that project's toolset, which is usually the dominant
cost.

### Output

The report is produced by a single awk program
(`~/.config/mise/scripts/profile_summary.awk`) over the timing log
(`~/.local/share/dotfiles/bash/profile_timing.log`), printed as a formatted
summary with rankings and percentages.

Example output (illustrative — your numbers will differ by machine, run and
cache warmth; re-run the steps above to refresh):

```text
=== Bash Startup Timing Summary ===
Rank  Sourced File                                        Time (ms)   Relative   Cumulative
----- -----------------------------------------           ---------   --------  -----------
1     ~/.bashrc.d/17-mise.sh                                 71.700     56.54%       56.54%
2     ~/.bashrc.d/08-homebrew.sh                             16.975     13.39%       69.92%
3     ~/.bashrc.d/82-carapace.sh                              6.780      5.35%       75.27%
4     /etc/bash_completion                                    3.651      2.88%       78.15%
5     ~/.bashrc.d/19-fnox.sh                                  3.517      2.77%       80.92%
6     ~/.bashrc.d/18-usage.sh                                 2.674      2.11%       83.03%
7     ~/.bashrc.d/25-zoxide.sh                                2.620      2.07%       85.10%
8     ~/.bashrc.d/10-nix.sh                                   0.214      0.17%       85.27%
9     ~/.bashrc.d/35-functions.sh                             0.080      0.06%       85.33%
10    ~/.bashrc.d/27-chezmoi.sh                               0.072      0.06%       85.39%
11    ~/.bashrc.d/55-task.sh                                  0.051      0.04%       85.43%
12    ~/.bashrc.d/57-yazi.sh                                  0.030      0.02%       85.45%
13    ~/.bashrc.d/45-julia.sh                                 0.028      0.02%       85.47%
14    ~/.bashrc.d/26-worktrunk.sh                             0.025      0.02%       85.49%
15    ~/.bashrc.d/60-tmux.sh                                  0.022      0.02%       85.51%
16    ~/.bashrc.d/32-nvim.sh                                  0.021      0.02%       85.52%
      TOTAL SOURCED                                         108.460     85.52%       85.52%
      TOTAL                                                 126.817       100%         100%
```

The report makes it easy to spot the slowest contributors; `mise` activation
dominates (~57% here), which is why startup caching is left to mise itself.

For end-to-end startup time, use `mise run bash:bench` in the current
directory. Extra arguments are appended to its hyperfine run, so variants can
be compared in one go:

```bash
mise run bash:bench "bash -ilc 'eval \"\$(wt config shell init bash)\"'"
```

### Notes

- Profiling only works with Bash 5+ (requires `$EPOCHREALTIME`)
- The timing log is overwritten at the start of each profiling session
- Log is stored at `~/.local/share/dotfiles/bash/profile_timing.log`
- Only files in `~/.bashrc.d/*.sh` and `/etc/bash_completion` are profiled
- Disable profiling by unsetting the variable: `unset BASH_PROFILE_TIMING`
- **Caveat**: Atuin files bypass profiling to preserve execution context.
  Atuin's bash-preexec hooks are extremely sensitive to execution context — even
  function wrappers change the call stack enough to break command recording

## Bash Configuration Files

The `~/.bashrc.d/` directory contains modular configuration files:

- Shell options and settings
- Tool integrations (mise, pitchfork, etc.)
- Aliases and functions
- Completion configurations

This modular approach makes it easy to manage and profile individual components
of the bash startup process.
