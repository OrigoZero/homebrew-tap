# OrigoZero Homebrew tap

Homebrew formulae for [Zero](https://origozero.ai), the game engine with Luau scripting and live multiplayer worlds on ZeroMind.

```sh
brew install origozero/tap/zero
```

Always type the full name `origozero/tap/zero`. Plain `brew install zero` installs a different tool from homebrew-core that also puts a `zero` command on your path; the two formulae conflict, so only one can be installed at a time. `origozero/tap/zero-engine` is an alias of the same formula.

Supported: macOS on Apple silicon and Linux x86_64 (glibc 2.39 or newer). Intel Macs are not supported.

## What it installs

The `zero` command-line client (with `zeromind` and `zero-shell`), from the newest [GitHub release](https://github.com/OrigoZero/zeromind-plugin/releases/latest) of [OrigoZero/zeromind-plugin](https://github.com/OrigoZero/zeromind-plugin), which holds its source, and Node.js as its dependency. The client is MIT licensed. Every release of the client moves this formula.

The Zero engine itself is not in the formula. The client downloads it on first use from origozero.ai, checks its SHA-256, and keeps it in your home directory (about 100 MB to download). `brew upgrade origozero/tap/zero` moves the client; `zero update` moves the engine.

## First run

```sh
brew install origozero/tap/zero
zero new "My Game"          # install the engine and start it on a new world, headless; no account needed
zero guide readme           # how to build in it
zero run 'return 1 + 1'     # run Luau in it (a file: zero run game.luau)
zero capture -o shot.png    # save what it renders; a new world is empty until you build in it
zero publish -m "v1"        # save it; prints a play link and a claim link
```

`zero new "My Game" --offline` keeps the game on this computer. `zero login` signs in to an account, and `zero doctor` checks every step with the fix for each one that fails.

`zero --help` lists every command. On Linux without a GPU, the engine renders on the CPU, and `zero new` sets up the driver for it.

## Uninstall

```sh
brew uninstall zero
```

The engine, its caches and your login stay in `~/.config/zero` and the engine's data directory (`~/.local/share/zero` on Linux, `~/Library/Application Support/zero` on macOS); remove them to clear everything.

## Tests

`./ci.sh [<branch>]` runs `brew style`, `brew audit --strict --online`, `brew install` and `brew test` over a branch of this repository, then installs the engine with `zero engine install`, checks it with `zero engine doctor`, makes a game with `zero new --offline` and looks at its picture: on Linux in a container made for the run (CPU rendering), and with `--here` on a Mac's own Homebrew (Metal). Run it before merging a change; OrigoZero runs the Linux half over `main` every night.

GitHub Actions is off in this repository. Every OrigoZero job runs on a machine of ours, never on a GitHub-hosted runner, and a runner of ours registered to a public repository would take a stranger's pull request once somebody approved its run. A fork's pull request is read, and brought onto a branch here when it is wanted.
