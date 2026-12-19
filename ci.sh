#!/usr/bin/env bash
# This tap's checks, run from a machine of ours.
#
# The repository is public and GitHub Actions is off in it: none of our jobs
# runs on a GitHub-hosted runner, and a self-hosted runner registered to a
# public repository takes a stranger's pull request once somebody approves its
# run. A maintainer runs this before merging a change to the tap, and
# OrigoZero/infra runs it over `main` every night.
#
#   ./ci.sh [<branch>]       on Linux: style, audit, install, test, then the
#                            engine with CPU rendering, in a container made for
#                            the run and removed at its end (podman or docker)
#   ./ci.sh --here [<branch>]
#                            the same on this machine's own Homebrew, with the
#                            engine on its GPU: the macOS run. It removes the
#                            formula and the tap at the end
#
# A branch is one of this repository's own (default: main), read from GitHub; a
# fork's is never fetched.
set -euo pipefail

TAP=origozero/tap
IMAGE="${ZERO_CI_IMAGE:-ghcr.io/homebrew/ubuntu24.04:latest}"

# What both runs do, given the branch and the rendering flag.
checks()
{
  local branch="$1" rendering="$2" checkout name
  export HOMEBREW_NO_AUTO_UPDATE=1 HOMEBREW_NO_ANALYTICS=1 HOMEBREW_NO_INSTALL_CLEANUP=1
  set -x
  brew tap "${TAP}"
  checkout="$(brew --repository "${TAP}")"
  git -C "${checkout}" fetch -q origin "refs/heads/${branch}"
  git -C "${checkout}" checkout -q --detach FETCH_HEAD
  brew trust "${TAP}" 2>/dev/null || true
  brew style "${TAP}"
  brew audit --strict --online --tap "${TAP}"
  brew install "${TAP}/zero"
  brew test --verbose "${TAP}/zero"
  # The zero-engine alias names the same formula.
  brew info --json=v2 "${TAP}/zero-engine" >/tmp/zero-engine.json
  name="$(python3 -c 'import json; print(json.load(open("/tmp/zero-engine.json"))["formulae"][0]["full_name"])')"
  [[ "${name}" == "${TAP}/zero" ]]
  zero --version
  zero --help
  # shellcheck disable=SC2086 # no flag, or one
  zero engine install ${rendering}
  zero engine status
  # shellcheck disable=SC2086
  zero engine doctor ${rendering}
}

here=false
if [[ "${1:-}" == --here ]]
then
  here=true
  shift
fi
branch="${1:-main}"

if ${here}
then
  trap 'brew uninstall --force "$TAP/zero" || true; brew untap --force "$TAP" || true' EXIT
  checks "${branch}" ""
else
  engine="${ZERO_CI_ENGINE:-$(command -v podman || command -v docker || true)}"
  [[ -n "${engine}" ]] || {
    echo "error: podman or docker is needed" >&2; exit 1
  }
  "${engine}" run --rm --init --cpus 4 --memory 8g --pids-limit 4096 "${IMAGE}" \
    bash -euo pipefail -c "TAP=${TAP}; $(declare -f checks); checks \"\$1\" --software-rendering" checks "${branch}"
fi
