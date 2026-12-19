# OrigoZero Homebrew tap

Homebrew formulae for [Zero](https://origozero.ai), the game engine with Luau scripting and live multiplayer worlds on ZeroMind.

```sh
brew install origozero/tap/zero
```

Always type the full name `origozero/tap/zero`. Plain `brew install zero` installs a different tool from homebrew-core that also puts a `zero` command on your path; the two formulae conflict, so only one can be installed at a time. `origozero/tap/zero-engine` is an alias of the same formula.

Supported: macOS on Apple silicon and Linux x86_64 (glibc 2.39 or newer). Intel Macs are not supported.

## What it installs

The `zero` command-line client (with `zeromind` and `zero-shell`), from the published npm package [`@origozero/zeromind`](https://www.npmjs.com/package/@origozero/zeromind), and Node.js as its dependency. The client is MIT licensed; its source is [OrigoZero/zeromind-plugin](https://github.com/OrigoZero/zeromind-plugin).

The Zero engine itself is not in the formula. The client downloads it on first use from origozero.ai, checks its SHA-256, and keeps it in your home directory (about 95 MB to download). `brew upgrade` moves the client; the engine is kept current by the client.

## First run

```sh
brew install origozero/tap/zero
zero login --no-browser                  # prints a URL and a code; a person approves it once
zero engine install                      # downloads and verifies the engine
zero engine doctor                       # checks the offscreen renderer (no login needed)
```

Then make a world, open a headless engine on it and run Luau:

```sh
export ZERO_CONTEXT=me
zero call world.create --input '{"name":"My Game"}'
zero open "My Game" --headless           # add --software-rendering on a machine without a GPU
zero call execute --input '{"code":"return 1 + 1"}'
zero call capture
```

`zero --help` lists every command. On Linux without a GPU, `zero engine install --software-rendering` installs a CPU Vulkan driver with apt (root or passwordless sudo).

## Uninstall

```sh
brew uninstall zero
```

The engine, its caches and your login stay in `~/.config/zero` and the engine's data directory (`~/.local/share/zero` on Linux, `~/Library/Application Support/zero` on macOS); remove them to clear everything.

## Tests

`./ci.sh [<branch>]` runs `brew style`, `brew audit --strict --online`, `brew install` and `brew test` over a branch of this repository, then installs the engine with `zero engine install` and checks it with `zero engine doctor`: on Linux in a container made for the run (CPU rendering), and with `--here` on a Mac's own Homebrew (Metal). Run it before merging a change; OrigoZero runs the Linux half over `main` every night.

GitHub Actions is off in this repository. Every OrigoZero job runs on a machine of ours, never on a GitHub-hosted runner, and a runner of ours registered to a public repository would take a stranger's pull request once somebody approved its run. A fork's pull request is read, and brought onto a branch here when it is wanted.
