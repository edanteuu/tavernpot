package tavernpot

import (
	"strings"
	"testing"

	"chain"
	"chain/banker"
)

var (
	alice = address("g1wdjkuer9wgc47h6lta047h6lta047h6l56jtjc")
	bob   = address("g1wfjkx6tsd9jkuap3ta047h6lta047h6lkk20gv")
	carol = address("g1u9y2v84r46emkld662waccfj3y6edajet2h2se")
)

func reset() {
	circles = nil
}

func payAs(cur realm, who address, id int, amount int64) string {
	testing.SetRealm(testing.NewUserRealm(who))
	testing.SetOriginSend(chain.Coins{{Denom: "ugnot", Amount: amount}})
	return Pay(cross(cur), id)
}

// abortsContains asserts fn aborts (panics across the realm boundary) with a
// message containing substr. Uses the VM's revive() builtin, the same
// mechanism uassert uses, without the external package dependency.
func abortsContains(t *testing.T, substr string, fn func()) {
	t.Helper()
	r := revive(fn)
	if r == nil {
		t.Fatalf("expected abort containing %q, got none", substr)
	}
	s, ok := r.(string)
	if !ok {
		t.Fatalf("expected string abort, got %T", r)
	}
	if !strings.Contains(s, substr) {
		t.Fatalf("abort %q does not contain %q", s, substr)
	}
}

func TestFullRotation(cur realm, t *testing.T) {
	reset()
	// Test-only funding: on a live chain each Pay's attached coins credit
	// the realm; the test VM needs the realm pre-funded to pay out.
	testing.IssueCoins(chain.PackageAddress("gno.land/r/g10smc3x4zjs887ulv6py3zt8qpp7ah64avl9jqz/tavernpot"),
		chain.Coins{{Denom: "ugnot", Amount: 1000000}})

	testing.SetRealm(testing.NewUserRealm(alice))
	id := CreateCircle(cross(cur), "Tavern Friends", 100)
	if id != 0 {
		t.Fatalf("expected circle id 0, got %d", id)
	}
	testing.SetRealm(testing.NewUserRealm(bob))
	JoinCircle(cross(cur), id)
	testing.SetRealm(testing.NewUserRealm(carol))
	JoinCircle(cross(cur), id)

	// Round 1: everyone pays 100, pot of 300 rotates to alice (first member).
	payAs(cur, alice, id, 100)
	payAs(cur, bob, id, 100)
	res := payAs(cur, carol, id, 100)
	if !strings.Contains(res, "pot to") {
		t.Fatalf("expected payout, got %q", res)
	}

	c := circles[id]
	if c.Round != 2 || c.Pot != 0 || c.TotalPaidOut != 300 || c.NextPayout != 1 {
		t.Fatalf("bad state after round 1: round=%d pot=%d paidout=%d next=%d",
			c.Round, c.Pot, c.TotalPaidOut, c.NextPayout)
	}

	banker_ := banker.NewBanker(banker.BankerTypeRealmSend, cur)
	if got := banker_.GetCoin(alice, "ugnot"); got != 300 {
		t.Fatalf("alice balance: expected 300, got %d", got)
	}

	// Round 2: pot rotates to bob.
	payAs(cur, alice, id, 100)
	payAs(cur, bob, id, 100)
	payAs(cur, carol, id, 100)
	if got := banker_.GetCoin(bob, "ugnot"); got != 300 {
		t.Fatalf("bob balance: expected 300, got %d", got)
	}
	if c.Round != 3 || c.TotalPaidOut != 600 || c.NextPayout != 2 {
		t.Fatalf("bad state after round 2: round=%d paidout=%d next=%d",
			c.Round, c.TotalPaidOut, c.NextPayout)
	}
}

func bidAs(cur realm, who address, id int, discount int64) {
	testing.SetRealm(testing.NewUserRealm(who))
	Bid(cross(cur), id, discount)
}

func TestBidding(cur realm, t *testing.T) {
	reset()
	testing.IssueCoins(chain.PackageAddress("gno.land/r/g10smc3x4zjs887ulv6py3zt8qpp7ah64avl9jqz/tavernpot"),
		chain.Coins{{Denom: "ugnot", Amount: 1000000}})

	testing.SetRealm(testing.NewUserRealm(alice))
	id := CreateCircle(cross(cur), "Lelang Circle", 100)
	testing.SetRealm(testing.NewUserRealm(bob))
	JoinCircle(cross(cur), id)
	testing.SetRealm(testing.NewUserRealm(carol))
	JoinCircle(cross(cur), id)

	// Round 1: carol outbids bob (50 > 30) and takes the pot early:
	// carol receives 300-50=250, alice and bob share the 50 discount (25 each).
	bidAs(cur, bob, id, 30)
	bidAs(cur, carol, id, 50)
	payAs(cur, alice, id, 100)
	payAs(cur, bob, id, 100)
	payAs(cur, carol, id, 100)

	banker_ := banker.NewBanker(banker.BankerTypeRealmSend, cur)
	if got := banker_.GetCoin(carol, "ugnot"); got != 250 {
		t.Fatalf("carol balance: expected 250, got %d", got)
	}
	if got := banker_.GetCoin(alice, "ugnot"); got != 25 {
		t.Fatalf("alice balance: expected 25, got %d", got)
	}
	if got := banker_.GetCoin(bob, "ugnot"); got != 25 {
		t.Fatalf("bob balance: expected 25, got %d", got)
	}

	// Carol already won this cycle: bidding again must abort.
	abortsContains(t, "already won", func() { bidAs(cur, carol, id, 10) })

	// Round 2: alice bids 10 and wins: 290 to alice, 5 each to bob and carol.
	bidAs(cur, alice, id, 10)
	payAs(cur, alice, id, 100)
	payAs(cur, bob, id, 100)
	payAs(cur, carol, id, 100)
	if got := banker_.GetCoin(alice, "ugnot"); got != 315 {
		t.Fatalf("alice balance round 2: expected 315, got %d", got)
	}
	if got := banker_.GetCoin(bob, "ugnot"); got != 30 {
		t.Fatalf("bob balance round 2: expected 30, got %d", got)
	}

	// Round 3: no bids, bob is the only member who has not won: full pot.
	payAs(cur, alice, id, 100)
	payAs(cur, bob, id, 100)
	payAs(cur, carol, id, 100)
	if got := banker_.GetCoin(bob, "ugnot"); got != 330 {
		t.Fatalf("bob balance round 3: expected 330, got %d", got)
	}

	c := circles[id]
	if c.Round != 4 || c.TotalPaidOut != 900 {
		t.Fatalf("bad final state: round=%d paidout=%d", c.Round, c.TotalPaidOut)
	}
	// Cycle completed: everyone may bid again.
	bidAs(cur, carol, id, 5)
}

func TestGuards(cur realm, t *testing.T) {
	reset()

	testing.SetRealm(testing.NewUserRealm(alice))
	id := CreateCircle(cross(cur), "Guard Circle", 50)
	testing.SetRealm(testing.NewUserRealm(bob))
	JoinCircle(cross(cur), id)

	// Wrong amount must abort.
	abortsContains(t, "payment must equal", func() { payAs(cur, alice, id, 49) })

	// Non-member must abort.
	abortsContains(t, "not a member", func() { payAs(cur, carol, id, 50) })

	// Double pay in the same round must abort.
	payAs(cur, alice, id, 50)
	abortsContains(t, "already paid", func() { payAs(cur, alice, id, 50) })

	// Joining after the first payment must abort.
	testing.SetRealm(testing.NewUserRealm(carol))
	abortsContains(t, "already started", func() { JoinCircle(cross(cur), id) })

	// Bid at or above the full pot must abort; non-member bid must abort.
	abortsContains(t, "bid must be", func() { bidAs(cur, bob, id, 100) })
	abortsContains(t, "not a member", func() { bidAs(cur, carol, id, 10) })
}

func TestRender(cur realm, t *testing.T) {
	reset()

	testing.SetRealm(testing.NewUserRealm(alice))
	id := CreateCircle(cross(cur), "Render Circle", 10)
	testing.SetRealm(testing.NewUserRealm(bob))
	JoinCircle(cross(cur), id)
	payAs(cur, alice, id, 10)

	home := Render("")
	if !strings.Contains(home, "Render Circle") {
		t.Fatalf("home render missing circle name: %q", home)
	}
	page := Render("circle/0")
	if !strings.Contains(page, "[x] "+string(alice)) {
		t.Fatalf("circle render missing paid mark for alice: %q", page)
	}
	if !strings.Contains(page, "[ ] "+string(bob)) {
		t.Fatalf("circle render missing unpaid mark for bob: %q", page)
	}
	info := CircleInfo(id)
	if !strings.Contains(info, "paid=1") || !strings.Contains(info, "pot=10") {
		t.Fatalf("unexpected CircleInfo: %q", info)
	}
}
