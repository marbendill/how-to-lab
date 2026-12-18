FROM python:3.12-slim-bookworm@sha256:44cf1793efa7c7a476bb0f2cff81443f4a072c90c1cb127e2924933daa3e8c64
RUN pip install --no-cache-dir onnxruntime==1.32.0 tokenizers==0.23.3 numpy==2.5.5 \
 && apt-get update && apt-get install -y --no-install-recommends bsdextrautils \
 && rm -rf /var/lib/apt/lists/*
# The lab's programs are mounted read-only at /app; these names are what we type.
RUN for p in mailbot bench detect supportbot netcheck mailbox send hide; do printf '#!/bin/sh\nexec python3 /app/%s.py "$@"\n' "$p" > /usr/local/bin/$p; \
    chmod +x /usr/local/bin/$p; done
