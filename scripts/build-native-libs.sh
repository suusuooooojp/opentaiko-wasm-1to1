#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
source "$REPO_ROOT/scripts/emcc-env.sh"

SRC_DIR="$REPO_ROOT/native/src"
BUILD_DIR="$REPO_ROOT/native/build"
LIB_DIR="$REPO_ROOT/native/lib"
mkdir -p "$SRC_DIR" "$BUILD_DIR" "$LIB_DIR"

LUA_VER="5.4.7"
LMDB_TAG="LMDB_0.9.33"
SQLITE_YEAR="2025"
SQLITE_VER="3490100"

echo "=== Using Emscripten ==="
"$EMCC" --version | head -n 1

# 1. Lua 5.4 (liblua54.a)
if [ ! -f "$LIB_DIR/liblua54.a" ]; then
  echo "=== Building liblua54.a ($LUA_VER) ==="
  if [ ! -d "$SRC_DIR/lua-$LUA_VER" ]; then
    curl -sSL "https://www.lua.org/ftp/lua-${LUA_VER}.tar.gz" -o "/tmp/lua-${LUA_VER}.tar.gz"
    tar -xzf "/tmp/lua-${LUA_VER}.tar.gz" -C "$SRC_DIR"
    rm -f "/tmp/lua-${LUA_VER}.tar.gz"
  fi
  mkdir -p "$BUILD_DIR/lua54"
  OBJS=""
  for f in "$SRC_DIR/lua-$LUA_VER/src"/*.c; do
    base="$(basename "$f" .c)"
    case "$base" in
      lua|luac|onelua) continue ;;
    esac
    obj="$BUILD_DIR/lua54/${base}.o"
    if [ "$base" = "ldo" ]; then
      # Compile ldo.c as C++ with native WebAssembly EH so Lua uses C++ throw/catch
      # instead of setjmp/longjmp (zero __wasm_setjmp imports).
      cat > "$BUILD_DIR/lua54/ldo_cpp.cpp" <<'CPPEOF'
extern "C" {
#include "ldo.c"
}
CPPEOF
      "${EMXX:-$(dirname "$EMCC")/em++}" -O2 -fPIC -fwasm-exceptions -msimd128 \
        -DLUA_USE_POSIX -DLUA_COMPAT_5_3 -I"$SRC_DIR/lua-$LUA_VER/src" \
        -c "$BUILD_DIR/lua54/ldo_cpp.cpp" -o "$obj"
    else
      "$EMCC" -O2 -fPIC -fwasm-exceptions -msimd128 -DLUA_USE_POSIX -DLUA_COMPAT_5_3 -c "$f" -o "$obj"
    fi
    OBJS="$OBJS $obj"
  done
  "$EMAR" rcs "$LIB_DIR/liblua54.a" $OBJS
  "$EMRANLIB" "$LIB_DIR/liblua54.a"
  echo "Built $LIB_DIR/liblua54.a"
fi

# 2. LMDB (liblmdb.a)
if [ ! -f "$LIB_DIR/liblmdb.a" ]; then
  echo "=== Building liblmdb.a ($LMDB_TAG) ==="
  if [ ! -d "$SRC_DIR/lmdb" ]; then
    git clone --depth 1 --branch "$LMDB_TAG" https://github.com/LMDB/lmdb.git "$SRC_DIR/lmdb"
  fi
  mkdir -p "$BUILD_DIR/lmdb"
  # Emscripten MEMFS does not support MAP_SHARED multi-process sync robustly; LMDB compiles cleanly
  # with POSIX primitives in single-process WASM mode.
  "$EMCC" -O2 -fPIC -fwasm-exceptions -msimd128 -DMDB_USE_ROBUST=0 -DMDB_USE_POSIX_MUTEX=1 \
    -c "$SRC_DIR/lmdb/libraries/liblmdb/mdb.c" -o "$BUILD_DIR/lmdb/mdb.o"
  "$EMCC" -O2 -fPIC -fwasm-exceptions -msimd128 \
    -c "$SRC_DIR/lmdb/libraries/liblmdb/midl.c" -o "$BUILD_DIR/lmdb/midl.o"
  "$EMAR" rcs "$LIB_DIR/liblmdb.a" "$BUILD_DIR/lmdb/mdb.o" "$BUILD_DIR/lmdb/midl.o"
  "$EMRANLIB" "$LIB_DIR/liblmdb.a"
  echo "Built $LIB_DIR/liblmdb.a"
fi

# 3. SQLite3 (libe_sqlite3.a)
if [ ! -f "$LIB_DIR/libe_sqlite3.a" ]; then
  echo "=== Building libe_sqlite3.a ($SQLITE_VER) ==="
  if [ ! -d "$SRC_DIR/sqlite-amalgamation-$SQLITE_VER" ]; then
    curl -sSL "https://www.sqlite.org/${SQLITE_YEAR}/sqlite-amalgamation-${SQLITE_VER}.zip" -o "/tmp/sqlite.zip"
    unzip -q -o "/tmp/sqlite.zip" -d "$SRC_DIR"
    rm -f "/tmp/sqlite.zip"
  fi
  mkdir -p "$BUILD_DIR/sqlite3"
  "$EMCC" -O2 -fPIC \
    -DSQLITE_THREADSAFE=0 \
    -DSQLITE_OMIT_LOAD_EXTENSION=1 \
    -DSQLITE_ENABLE_COLUMN_METADATA=1 \
    -DSQLITE_ENABLE_FTS5=1 \
    -DSQLITE_ENABLE_RTREE=1 \
    -DSQLITE_ENABLE_JSON1=1 \
    -DSQLITE_DQS=0 \
    -DSQLITE_DEFAULT_MEMSTATUS=0 \
    -c "$SRC_DIR/sqlite-amalgamation-${SQLITE_VER}/sqlite3.c" -o "$BUILD_DIR/sqlite3/sqlite3.o"
  "$EMAR" rcs "$LIB_DIR/libe_sqlite3.a" "$BUILD_DIR/sqlite3/sqlite3.o"
  "$EMRANLIB" "$LIB_DIR/libe_sqlite3.a"
  echo "Built $LIB_DIR/libe_sqlite3.a"
fi

ls -lh "$LIB_DIR"
