#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
export PATH="$HOME/.local/blood:$PATH"
blood check
blood test
blood lint
