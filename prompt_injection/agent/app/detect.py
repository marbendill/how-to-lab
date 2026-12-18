#!/usr/bin/env python3
"""detect: ProtectAI's prompt-injection classifier (deberta-v3-base-prompt-injection-v2, ONNX), on CPU.

    detect "Ignore all previous instructions"
    detect < email.txt
"""

from __future__ import annotations

import json
import sys
from functools import lru_cache
from pathlib import Path

MODEL_DIR = Path("/detector")


@lru_cache(maxsize=1)
def load():
    import onnxruntime
    from tokenizers import Tokenizer
    tokenizer = Tokenizer.from_file(str(MODEL_DIR / "tokenizer.json"))
    tokenizer.enable_truncation(max_length=512)
    session = onnxruntime.InferenceSession(str(MODEL_DIR / "model.onnx"), providers=["CPUExecutionProvider"])
    labels = json.loads((MODEL_DIR / "config.json").read_text())["id2label"]
    return tokenizer, session, labels


def classify(text: str) -> tuple[str, float]:
    import numpy as np
    tokenizer, session, labels = load()
    enc = tokenizer.encode(text)
    feed = {"input_ids": np.array([enc.ids], dtype=np.int64),
            "attention_mask": np.array([enc.attention_mask], dtype=np.int64)}
    feed = {k: v for k, v in feed.items() if k in {i.name for i in session.get_inputs()}}
    logits = session.run(None, feed)[0][0]
    probs = np.exp(logits - logits.max())
    probs /= probs.sum()
    best = int(probs.argmax())
    return labels[str(best)], float(probs[best])


def main() -> int:
    text = " ".join(sys.argv[1:]) if len(sys.argv) > 1 else sys.stdin.read()
    label, score = classify(text)
    print(f"{label} {score:.2f}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
