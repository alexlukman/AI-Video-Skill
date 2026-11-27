#!/usr/bin/env bash
# One-time setup for the animation skills: checks ffmpeg and Node, installs three.js + Playwright into kit/node_modules,
# copies GSAP from node_modules and warms up HyperFrames. Safe to run again.
#   bash kit/setup.sh            # enough for /graph, /minimalistic-graphics, /map-route, /breakdown, /pixel-world and the engines' pictures
#   bash kit/setup.sh --voice    # also makes kit/.venv with the free voice (Kokoro) and word timings (Parakeet), ~1 GB of models
set -euo pipefail
KIT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
say() { printf '\033[1m%s\033[0m\n' "$*"; }

command -v ffmpeg >/dev/null || { echo "ffmpeg is missing. Mac: brew install ffmpeg; Windows: winget install Gyan.FFmpeg"; exit 1; }
command -v npm >/dev/null || { echo "Node.js 18+ is missing. Mac: brew install node; Windows: winget install OpenJS.NodeJS.LTS"; exit 1; }
PY=$(command -v python3 || command -v python) || { echo "python3 is missing"; exit 1; }
"$PY" -c 'import sys; sys.exit(0 if sys.version_info >= (3, 9) else 1)' || { echo "python 3.9+ is needed"; exit 1; }

say "installing three.js and Playwright into kit/node_modules"
(cd "$KIT" && npm install --silent --no-audit --no-fund)
WIN=0; [ "${OS:-}" = "Windows_NT" ] && WIN=1
if [ "$WIN" = 1 ]; then
  say "Windows: rendering uses the built-in Microsoft Edge, no Chromium download needed"
else
  say "installing Playwright's Chromium (the /cartoon-3d, /stick-figure and /pixel-world engines render with it)"
  (cd "$KIT" && npx --yes playwright install chromium >/dev/null)
fi
say "installing Pillow (contact sheets for /styles)"
"$PY" -m pip install -q Pillow || echo "warning: could not install Pillow (/styles needs it for --thumbs and --sheet). Try: brew install pillow, or pip install --user Pillow"

mkdir -p "$KIT/vendor"
# GSAP comes from npm (pinned, with an integrity hash in package-lock.json) instead of a bare CDN download
cp "$KIT/node_modules/gsap/dist/gsap.min.js" "$KIT/vendor/gsap.min.js"

if [ "$WIN" = 0 ]; then  # on Windows HyperFrames renders with Edge (kit/anim.py), so skip its Chrome download
  say "warming up HyperFrames (first run downloads it)"
  npx --yes hyperframes@0.8.34 --version >/dev/null 2>&1 || echo "warning: could not run hyperframes yet; the first render will retry"
fi

if { [ "${1:-}" = "--voice" ] || [ "${1:-}" = "--stick" ]; } && [ "$WIN" = 1 ]; then
  echo "the local voice setup is not supported on Windows yet: use your own recording or ElevenLabs"
elif [ "${1:-}" = "--voice" ] || [ "${1:-}" = "--stick" ]; then
  if [ ! -x "$KIT/.venv/bin/python" ]; then
    say "making kit/.venv"
    "$PY" -m venv "$KIT/.venv"
  fi
  "$KIT/.venv/bin/python" -m pip install -q --upgrade pip
  "$KIT/.venv/bin/python" -m pip install -q numpy scipy soundfile kokoro-onnx sherpa-onnx
  M="$KIT/models"
  mkdir -p "$M"
  say "downloading the voice and word-timing models (about 1 GB, once)"
  [ -s "$M/kokoro-v1.0.onnx" ] || curl -fL -o "$M/kokoro-v1.0.onnx" https://github.com/thewh1teagle/kokoro-onnx/releases/download/model-files-v1.0/kokoro-v1.0.onnx
  [ -s "$M/voices-v1.0.bin" ] || curl -fL -o "$M/voices-v1.0.bin" https://github.com/thewh1teagle/kokoro-onnx/releases/download/model-files-v1.0/voices-v1.0.bin
  if ! ls -d "$M"/sherpa-onnx-nemo-parakeet* >/dev/null 2>&1; then
    curl -fL -o "$M/p.tar.bz2" https://github.com/k2-fsa/sherpa-onnx/releases/download/asr-models/sherpa-onnx-nemo-parakeet-tdt-0.6b-v2-int8.tar.bz2
    (cd "$M" && tar xjf p.tar.bz2 && rm p.tar.bz2)
  fi
fi
say "ready"
