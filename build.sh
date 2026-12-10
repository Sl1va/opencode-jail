#!/usr/bin/env bash
set -euo pipefail

docker build \
  -t ubuntu-opencode-el \
  .
