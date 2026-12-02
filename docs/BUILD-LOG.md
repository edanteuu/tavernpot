# Build log

## 2 Dec 2026 — Onyx deployment and on-chain demo

- Realm deployed to Onyx (`onyx-1`): addpkg tx `S4Yt1MrNHzKJKLaW3aGe5yzB29ylkcZf5Du/L9M/a/U=`, height 1562109, `success:true`.
- Realm address: `gno.land/r/g10smc3x4zjs887ulv6py3zt8qpp7ah64avl9jqz/tavernpot`
- gnoweb: https://onyx.gno.land/r/g10smc3x4zjs887ulv6py3zt8qpp7ah64avl9jqz/tavernpot
- On-chain demo (3 funded demo accounts, contribution 100000ugnot):
  - CreateCircle tx `1fzU90rz/Gz7fTuRPOgQ5GH3t0gvlXW2fXc3/rh4zJo=`
  - Round 1 (no bids): pot rotates to Alice, 300000ugnot.
  - Round 2 (bids: Bob 20000, Carol 50000): Carol receives 250000ugnot early; Alice and Bob each receive 25000ugnot from the discount.
  - Final state: `round=3 pot=0 paidout=600000`; balances reconcile exactly (Alice 1783300, Bob 1760900, Carol 1986400 ugnot after fees).
- Tests: `gno test -v ./realm/tavernpot` — 4/4 PASS (rotation, bidding, guards, render).
