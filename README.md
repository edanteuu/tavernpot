# TavernPot — Bidding Arisan on Gno.land

TavernPot is an on-chain **arisan lelang** (bidding rotating savings circle) built as a Gno realm for the Gnome Tavern hackathon.

In a classic arisan, a group pools a fixed contribution every round and one member takes the whole pot in rotation. In the bidding variant — widely used in Indonesia — members who want the pot early bid a discount for it. TavernPot puts both rules in public code:

- Every round, each member pays the circle's fixed contribution in ugnot.
- Members who have not yet won this cycle may `Bid` a discount.
- When the last payment lands, the highest bidder receives the pot minus their discount, and the discount is split equally among the other members.
- With no bids, the pot rotates in member order.
- The realm holds the pot between payments. No organizer ever touches the money, and the full ledger renders on gnoweb.

## Why on-chain

Off-chain arisan runs on trust in one organizer who holds everyone's money. TavernPot removes that person: contributions, bids, payouts, and the payout order are all enforced by the realm and readable by anyone.

## Realm API

| Function | What it does |
| --- | --- |
| `CreateCircle(name, contribution)` | Opens a circle; caller is the first member. Returns the circle ID. |
| `JoinCircle(id)` | Joins a circle before its first payment lands. |
| `Bid(id, discount)` | Places or updates your discount bid for this round's pot. |
| `Pay(id)` | Pays your contribution (attach exactly the contribution in ugnot). Triggers distribution when everyone has paid. |
| `CircleInfo(id)` | Machine-readable circle summary. |
| `Render("")` / `Render("circle/<id>")` | gnoweb pages: circle list and per-circle ledger with paid marks, bids, and cycle winners. |

Safety rules enforced in code: only direct user calls may create, join, bid, or pay; payments must equal the contribution exactly; nobody can pay twice in a round, join mid-round, bid at or above the full pot, or win twice in one cycle.

## Demo flow

1. Alice creates "Tavern Friends" with a 100000ugnot contribution.
2. Bob and Carol join.
3. Round 1 (no bids): everyone pays, Alice takes the 300000ugnot pot in rotation.
4. Round 2 (bidding): Bob bids 20000, Carol bids 50000. Everyone pays; Carol takes 250000ugnot early, and Alice and Bob each receive 25000ugnot from Carol's discount.

## Run the tests

```bash
gno test -v ./realm/tavernpot
```

Tests cover full rotation, bidding distribution, cycle reset, guard aborts (wrong amount, double pay, late join, oversized bid, repeat win), and rendering.

## Live on Onyx

- Realm: `gno.land/r/g10smc3x4zjs887ulv6py3zt8qpp7ah64avl9jqz/tavernpot`
- gnoweb: https://onyx.gno.land/r/g10smc3x4zjs887ulv6py3zt8qpp7ah64avl9jqz/tavernpot
- Deploy tx: `S4Yt1MrNHzKJKLaW3aGe5yzB29ylkcZf5Du/L9M/a/U=` (height 1562109)
- On-chain demo completed 2 Dec 2026: two rounds, 600000ugnot paid out, balances reconcile exactly. Full record in `docs/BUILD-LOG.md`.

## Deploy

`scripts/deploy.sh` deploys the realm to the Onyx testnet (`onyx-1`) and verifies its Render page. The realm is stdlib-only (strconv, strings, chain, chain/banker, chain/runtime/unsafe).

## Roadmap (retention plan)

- Member nicknames and circle invite links
- Late-payment reputation score per member
- Cycle completion certificates rendered on-chain
- Mainnet deployment once the testnet circle completes a full cycle

## License

MIT
