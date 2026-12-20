package ohsp_test

import "core:crypto"
import r "core:crypto/ristretto255"
import "core:testing"
import ohsp "../src"

bytes_of :: proc(p: ^ohsp.Point) -> (b: [r.ELEMENT_SIZE]byte) {
	r.ge_bytes(p, b[:])
	return
}

same :: proc(a, b: ^ohsp.Point) -> bool {
	return r.ge_equal(a, b) == 1
}

test_deck :: proc(t: ^testing.T) -> (sid: ohsp.Session_Id, d: ohsp.Deck) {
	crypto.rand_bytes(sid[:])
	ok: bool
	d, ok = ohsp.new_deck(&sid)
	testing.expect(t, ok, "deck must build")
	return
}

// A01: every card round-trips, locks commute, and both unlock orders give the card back.
@(test)
m1_a01_roundtrip_both_orders :: proc(t: ^testing.T) {
	_, d := test_deck(t)
	for &p, i in d {
		a, b := ohsp.rand_key(), ohsp.rand_key()
		pa, pb := ohsp.lock(&a, &p), ohsp.lock(&b, &p)
		ab, ba := ohsp.lock(&b, &pa), ohsp.lock(&a, &pb)
		testing.expect(t, same(&ab, &ba), "locks must commute")
		a_first, b_first := ohsp.unlock(&a, &ab), ohsp.unlock(&b, &ab)
		x, y := ohsp.unlock(&b, &a_first), ohsp.unlock(&a, &b_first)
		testing.expect_value(t, ohsp.identify(&d, &x), i)
		testing.expect_value(t, ohsp.identify(&d, &y), i)
	}
}

// A02: k · invert(k) == 1, and keys are never zero.
@(test)
m1_a02_inverse_identity :: proc(t: ^testing.T) {
	one, zero: ohsp.Scalar
	r.sc_set_u64(&one, 1)
	for _ in 0 ..< 32 {
		k := ohsp.rand_key()
		inv := ohsp.invert(&k)
		prod: ohsp.Scalar
		r.sc_mul(&prod, &k, &inv)
		testing.expect(t, r.sc_equal(&prod, &one) == 1, "k * k^-1 must be 1")
		testing.expect(t, r.sc_equal(&k, &zero) == 0, "key must be non-zero")
	}
	inv1 := ohsp.invert(&one)
	testing.expect(t, r.sc_equal(&inv1, &one) == 1)
}

// A04: the stdlib rejects non-canonical point encodings; a locked card is not a deck card.
@(test)
m1_a04_reject_bad_points :: proc(t: ^testing.T) {
	bad: [r.ELEMENT_SIZE]byte
	for &b in bad do b = 0xff
	p: ohsp.Point
	testing.expect(t, !r.ge_set_bytes(&p, bad[:]), "non-canonical encoding must be rejected")
	_, d := test_deck(t)
	k := ohsp.rand_key()
	c := ohsp.lock(&k, &d[0])
	testing.expect_value(t, ohsp.identify(&d, &c), -1)
}

// A05: card mapping is deterministic, unique within a deck, and different across sessions.
@(test)
m1_a05_domain_separation :: proc(t: ^testing.T) {
	sid, d := test_deck(t)
	again := ohsp.card(&sid, 3)
	testing.expect(t, same(&again, &d[3]), "same session and id must give the same point")
	other := sid
	other[0] ~= 1
	moved := ohsp.card(&other, 3)
	testing.expect(t, bytes_of(&moved) != bytes_of(&d[3]), "another session must give another point")
}

// B01 (negative control): with the banned i·G encoding, lock(k, 2G) == 2·lock(k, G), so one known card
// identifies all the others. Hashed cards have no such relation.
@(test)
m1_b01_generator_multiples_leak :: proc(t: ^testing.T) {
	k := ohsp.rand_key()
	g, g2: ohsp.Point
	r.ge_generator(&g)
	r.ge_add(&g2, &g, &g)
	lg, lg2 := ohsp.lock(&k, &g), ohsp.lock(&k, &g2)
	twice: ohsp.Point
	r.ge_add(&twice, &lg, &lg)
	testing.expect(t, same(&twice, &lg2), "i·G encoding leaks: this relation must hold")

	_, d := test_deck(t)
	l0, l1 := ohsp.lock(&k, &d[0]), ohsp.lock(&k, &d[1])
	r.ge_add(&twice, &l0, &l0)
	testing.expect(t, !same(&twice, &l1), "hashed cards must not be related this way")
}
