#!/bin/bash
# Deploy TavernPot to the Onyx testnet (chain onyx-1).
# Requires: gnokey on PATH, a funded key in $GNOKEY_HOME named $KEY_NAME,
# and RPC access to https://rpc.onyx.testnets.gno.land:443 (direct or relay).
set -eu
REMOTE=${REMOTE:-https://rpc.onyx.testnets.gno.land:443}
KEY_NAME=${KEY_NAME:-tavernpot-deployer}
GNOKEY_HOME=${GNOKEY_HOME:-$HOME/.config/gno}
ADDR=$(gnokey list --home "$GNOKEY_HOME" | grep "$KEY_NAME" | grep -o 'g1[a-z0-9]*' | head -1)
REALM="gno.land/r/$ADDR/tavernpot"
echo "Deploying $REALM"
gnokey query "bank/balances/$ADDR" -remote "$REMOTE"
gnokey maketx addpkg -pkgpath "$REALM" -pkgdir "$(dirname "$0")/../realm/tavernpot" \
  -gas-fee 200000ugnot -gas-wanted 20000000 \
  -chainid onyx-1 -remote "$REMOTE" --home "$GNOKEY_HOME" "$KEY_NAME"
gnokey query "vm/qrender" --data "$REALM:" -remote "$REMOTE"
