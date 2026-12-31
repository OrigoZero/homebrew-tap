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
#                            engine with CPU rendering and a first game's
#                            picture, in a container made for the run and
#                            removed at its end (podman or docker)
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

# Count the colours of a PNG (8 bits a channel, not interlaced: the engine's own
# pictures), and fail on one with fewer than it should show.
has_colours()
{
  python3 - "$1" "$2" <<'PYTHON'
import struct, sys, zlib

file = open(sys.argv[1], "rb").read()
at, header, packed = 8, None, b""
while at < len(file):
    size, kind = struct.unpack(">I4s", file[at:at + 8])
    body = file[at + 8:at + 8 + size]
    if kind == b"IHDR":
        header = struct.unpack(">IIBBBBB", body)
    elif kind == b"IDAT":
        packed += body
    at += 12 + size
width, height, depth, kind, _, _, interlace = header
channels = {0: 1, 2: 3, 4: 2, 6: 4}[kind]
assert depth == 8 and not interlace, f"depth {depth}, interlace {interlace}"
raw, stride = zlib.decompress(packed), width * channels
seen, above = set(), bytearray(stride)
for y in range(height):
    start = y * (stride + 1)
    how, row = raw[start], bytearray(raw[start + 1:start + 1 + stride])
    for x in range(stride):
        left = row[x - channels] if x >= channels else 0
        corner = above[x - channels] if x >= channels else 0
        up = above[x]
        if how == 1:
            row[x] = (row[x] + left) & 255
        elif how == 2:
            row[x] = (row[x] + up) & 255
        elif how == 3:
            row[x] = (row[x] + (left + up) // 2) & 255
        elif how == 4:
            guess = left + up - corner
            near = min((left, up, corner), key=lambda v: abs(guess - v))
            row[x] = (row[x] + near) & 255
    seen.update(bytes(row[x:x + min(channels, 3)]) for x in range(0, stride, channels))
    above = row
print(f"{sys.argv[1]}: {width}x{height}, {len(seen)} colours")
sys.exit(0 if len(seen) >= int(sys.argv[2]) else f"a picture of at least {sys.argv[2]} colours was expected")
PYTHON
}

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
  # The first step the formula teaches, up to a picture: a new world starts
  # empty, so it gets a lit cube and a camera first.
  cd "$(mktemp -d)"
  # shellcheck disable=SC2086
  zero new "Tap check" --offline ${rendering}
  zero run '
    entity.spawn("cube", { position = { 0, 1, 0 }, components = { Model = { model = "cube" } } })
    entity.spawn("sun", { components = { Light = { kind = "directional", direction = { -0.4, -1, -0.7 }, intensity = 1.5 } } })
    local view = entity.spawn("view", { position = { 2, 2.5, 3 }, components = { Camera = {} } })
    view:lookAt({ 0, 1, 0 })
    camera.setEditorOverride(view.id)
    return "a lit cube, seen from the camera"'
  zero capture -o shot.png
  zero close
  # The dark behind the cube, and a shade of its own on each of three faces.
  has_colours shot.png 4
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
    bash -euo pipefail -c "TAP=${TAP}; $(declare -f has_colours checks); checks \"\$1\" --software-rendering" checks "${branch}"
fi
