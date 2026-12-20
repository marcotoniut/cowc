package ohsp

import "core:crypto"
import r "core:crypto/ristretto255"
import "core:crypto/sha3"

Point :: r.Group_Element
Scalar :: r.Scalar
Session_Id :: [32]byte

DECK :: 6 // card ids 0..5, the id is also the rank
Deck :: [DECK]Point

// q - 2, little-endian, where q is the ristretto255 group order. Used by invert.
@(private)
Q_MINUS_2 := [32]byte {
	0xeb, 0xd3, 0xf5, 0x5c, 0x1a, 0x63, 0x12, 0x58, 0xd6, 0x9c, 0xf7, 0xa2, 0xde, 0xf9, 0xde, 0x14,
	0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x10,
}

// >cards: hash (domain, session, id) into a point. Fixed-size fields, so no length prefixes needed.
card :: proc(sid: ^Session_Id, id: int) -> (p: Point) {
	h: [r.WIDE_ELEMENT_SIZE]byte
	idb := transmute([4]byte)u32le(u32(id))
	ctx: sha3.Context
	sha3.init_512(&ctx)
	sha3.update(&ctx, transmute([]byte)string("ohsp/v1/card"))
	sha3.update(&ctx, sid[:])
	sha3.update(&ctx, idb[:])
	sha3.final(&ctx, h[:])
	r.ge_set_wide_bytes(&p, h[:])
	return
}

// Public starting deck. Fails on an identity point or two equal cards.
new_deck :: proc(sid: ^Session_Id) -> (d: Deck, ok: bool) {
	for i in 0 ..< DECK {
		d[i] = card(sid, i)
		if r.ge_is_identity(&d[i]) == 1 do return
		for j in 0 ..< i do if r.ge_equal(&d[i], &d[j]) == 1 do return
	}
	return d, true
}

// Index of p in the public deck, or -1.
identify :: proc(d: ^Deck, p: ^Point) -> int {
	for &c, i in d do if r.ge_equal(&c, p) == 1 do return i
	return -1
}

// Uniform non-zero scalar from 64 bytes of OS entropy.
rand_key :: proc() -> (k: Scalar) {
	zero: Scalar
	for {
		b: [r.WIDE_SCALAR_SIZE]byte
		crypto.rand_bytes(b[:])
		r.sc_set_bytes_wide(&k, b[:])
		crypto.zero_explicit(&b, size_of(b))
		if r.sc_equal(&k, &zero) == 0 do return
	}
}

// key⁻¹ = key^(q-2) (Fermat). The exponent is public, so the square/multiply pattern leaks nothing.
invert :: proc(k: ^Scalar) -> (inv: Scalar) {
	r.sc_set_u64(&inv, 1)
	for i := 255; i >= 0; i -= 1 {
		r.sc_square(&inv, &inv)
		if (Q_MINUS_2[i / 8] >> uint(i % 8)) & 1 == 1 do r.sc_mul(&inv, &inv, k)
	}
	return
}

lock :: proc(k: ^Scalar, p: ^Point) -> (c: Point) {
	r.ge_scalarmult(&c, p, k)
	return
}

unlock :: proc(k: ^Scalar, c: ^Point) -> Point {
	inv := invert(k)
	return lock(&inv, c)
}
