#!/usr/bin/env bash
set -euo pipefail

SPEC_KIT_VERSION="v1.5.0"

echo "Installing specify-cli ${SPEC_KIT_VERSION} via uv..."
uv tool install specify-cli --from "git+https://github.com/github/spec-kit.git@${SPEC_KIT_VERSION}"

echo "specify-cli installed successfully."