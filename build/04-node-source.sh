#!/bin/bash
# Step 3 (MSYS2 shell): get the node source at the release tag and point it at the patched rust-rapidsnark.
set -ex
WORK="${WORK:-/c/lb/src}"; TAG="${TAG:-0.4.0}"; HERE="$(cd "$(dirname "$0")" && pwd)"
cd "$WORK"
[ -d logos-blockchain ] || git clone https://github.com/logos-blockchain/logos-blockchain.git
( cd logos-blockchain && git fetch origin tag "$TAG" --no-tags && git checkout -q "$TAG" && git describe --tags )
# rust-rapidsnark at the revision pinned in logos-blockchain's Cargo.lock, plus the Windows patch
REV=$(grep -A2 'name = "rust-rapidsnark"' logos-blockchain/Cargo.lock | sed -n 's/.*#\([0-9a-f]\{40\}\)".*/\1/p' | head -1)
[ -d rust-rapidsnark ] || git clone https://github.com/logos-blockchain/logos-blockchain-rust-rapidsnark.git rust-rapidsnark
( cd rust-rapidsnark && git checkout -q "$REV" && (git apply --check "$HERE/patches/rust-rapidsnark-windows.patch" 2>/dev/null && git apply "$HERE/patches/rust-rapidsnark-windows.patch" || echo "patch already applied?") )
cd logos-blockchain
# Build 16: node 0.4.0 + the Windows patch (builds 15/16 add the chain-network sync fixes to the build 13 patch: non-Windows-only .latest log symlink, build-11 Blend proposal budget,
# PoW re-claim of unsettled claims on the 0.4.0 era schedule, channel/SDP C API). The memfix and leadership changes of
# the 0.3.4 patches are upstream in 0.4.0. For TAG=0.3.4 the old v11 + v12-memfix patches are applied instead.
if [ "$TAG" = "0.4.0" ]; then
  NODE_PATCH="$HERE/patches/node-0.4.0-v16.patch"
  if git apply --check "$NODE_PATCH" 2>/dev/null; then git apply "$NODE_PATCH"; else echo "node patch already applied?"; fi
else
  NODE_PATCH="$HERE/patches/node-0.3.4-v11.patch"
  MEMFIX_PATCH="$HERE/patches/node-0.3.4-v12-memfix.patch"
  if git apply --check "$NODE_PATCH" 2>/dev/null; then git apply "$NODE_PATCH"; else echo "node patch already applied?"; fi
  if git apply --check "$MEMFIX_PATCH" 2>/dev/null; then git apply "$MEMFIX_PATCH"; else echo "memfix patch already applied?"; fi
fi
grep -q 'patch."https://github.com/logos-blockchain/logos-blockchain-rust-rapidsnark.git"' Cargo.toml || printf '\n[patch."https://github.com/logos-blockchain/logos-blockchain-rust-rapidsnark.git"]\nrust-rapidsnark = { path = "../rust-rapidsnark/crates" }\n' >> Cargo.toml
