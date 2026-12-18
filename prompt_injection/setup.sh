#!/usr/bin/env bash
# One-time setup for the prompt injection lab. This step is ONLINE, and it runs outside the lab:
# it builds the lab image, pulls the model and downloads the injection detector into two Docker volumes.
# The lab (compose.yaml) then mounts those volumes read-only on a network with no way out.
# Safe to run again: it skips what is already there.
#
# Downloads (about 5 GB in all):
#   Docker images   ollama/ollama, axllent/mailpit, python:3.12-slim (Docker Hub), pinned by digest
#   Python packages onnxruntime, tokenizers, numpy (PyPI), pinned versions
#   The model       qwen3.5:4b from the Ollama library (https://ollama.com/library/qwen3.5), ~3.3 GB
#   The detector    protectai/deberta-v3-base-prompt-injection-v2, ONNX files from Hugging Face,
#                   at a pinned commit (https://huggingface.co/protectai/deberta-v3-base-prompt-injection-v2)
set -euo pipefail
cd "$(dirname "$0")"
MODEL=qwen3.5:4b
OLLAMA=ollama/ollama:0.40.23@sha256:fd07cd63f1f4bd2243d7d85d1b1b0ab89404ce29f21ad87128bf5e75426c93d8
DETECTOR=protectai/deberta-v3-base-prompt-injection-v2
DETECTOR_REV=90c9989b1a342275dd0d1a95aad283c04e075671   # pinned commit of the model repo
IMAGE=howto-lab/prompt-injection:1

docker volume create prompt-injection-lab-models >/dev/null
docker volume create prompt-injection-lab-detector >/dev/null
docker compose -f compose.yaml pull ollama mail
docker compose -f compose.yaml build agent

# The model, pulled by a throwaway Ollama on Docker's default network (not the lab network).
docker rm -f prompt-injection-lab-setup >/dev/null 2>&1 || true
docker run -d --name prompt-injection-lab-setup -e OLLAMA_MODELS=/models \
  -v prompt-injection-lab-models:/models "$OLLAMA" >/dev/null
trap 'docker rm -f prompt-injection-lab-setup >/dev/null 2>&1 || true' EXIT
until docker exec prompt-injection-lab-setup ollama list >/dev/null 2>&1; do sleep 1; done
docker exec prompt-injection-lab-setup ollama pull "$MODEL"
docker exec prompt-injection-lab-setup ollama show "$MODEL" --modelfile | head -n 3

# The detector: the ONNX export from the model's own repository, at a pinned commit.
docker run --rm -i -v prompt-injection-lab-detector:/detector "$IMAGE" python3 - "$DETECTOR" "$DETECTOR_REV" <<'EOF'
import sys, urllib.request, pathlib
repo, rev = sys.argv[1], sys.argv[2]
out = pathlib.Path("/detector")
for name in ["config.json", "model.onnx", "tokenizer.json", "special_tokens_map.json", "tokenizer_config.json"]:
    target = out / name
    if not target.exists():
        urllib.request.urlretrieve(f"https://huggingface.co/{repo}/resolve/{rev}/onnx/{name}", target)
    print(f"{name} {target.stat().st_size} bytes")
(out / "REVISION").write_text(f"{repo}@{rev}\n")
EOF
echo "setup done: model $MODEL, detector $DETECTOR@$DETECTOR_REV"
