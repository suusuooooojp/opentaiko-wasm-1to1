#!/usr/bin/env bash
set -euo pipefail

export DOTNET_ROOT="${DOTNET_ROOT:-/workspace/.dotnet}"
export PATH="$DOTNET_ROOT:$PATH"

SDK_ROOT="$(ls -d "$DOTNET_ROOT"/packs/Microsoft.NET.Runtime.Emscripten.3.1.56.Sdk.linux-x64/*/tools | sort -V | tail -n 1)"
CACHE_ROOT="$(ls -d "$DOTNET_ROOT"/packs/Microsoft.NET.Runtime.Emscripten.3.1.56.Cache.linux-x64/*/tools | sort -V | tail -n 1)"

export EMSDK_TOOLS="$SDK_ROOT"
export EMCC="$SDK_ROOT/emscripten/emcc"
export EMAR="$SDK_ROOT/emscripten/emar"
export EMRANLIB="$SDK_ROOT/emscripten/emranlib"
export EM_CONFIG="/tmp/.emscripten-dotnet10"

# Always keep FROZEN_CACHE=True so we never wipe dotnet's prebuilt Emscripten sysroot cache.
cat > "$EM_CONFIG" <<EOF
EMSCRIPTEN_ROOT = '$SDK_ROOT/emscripten'
LLVM_ROOT = '$SDK_ROOT/bin'
BINARYEN_ROOT = '$SDK_ROOT'
NODE_JS = '/usr/bin/node'
CACHE = '$CACHE_ROOT/emscripten/cache'
FROZEN_CACHE = True
EOF
