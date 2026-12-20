# Optimistic Hidden-State Protocol (Odin)

**Lane:** Code Olympics Winter 2026, **Sprint** (at most 300 countable lines, standard library only).

Two players who don't trust each other shuffle, draw and reveal cards from a known deck with no trusted server.
They play first. At the end both reveal their session secrets, and an independent audit replays the signed
transcript and names whoever cheated in a way it can prove.

> Research prototype. It is **not** proven secure, and passing tests does not establish cryptographic security.

## How to run

Needs the Odin compiler (tested with `dev-2026-09` on macOS x86_64). No other dependencies.

```sh
odin test tests -out:build/tests -vet -strict-style   # unit and cheat tests
tools/loc.sh                                         # countable line count of src/ (contest rules)
```

## Layout

| Path | Counted | Contents |
|------|---------|----------|
| `src/` | yes | protocol package `ohsp` |
| `tests/` | no | `core:testing` tests, including cheat scenarios |
| `tools/loc.sh` | no | line counter (skips blank lines and `//` comments, lines over 120 chars count as several) |

## Construction

| Piece | Choice | Odin package |
|-------|--------|--------------|
| Group | ristretto255 | `core:crypto/ristretto255` |
| Encryption | commutative: `lock(k, P) = k·P`, `unlock(k, C) = k⁻¹·C` | (built on the group) |
| Signatures | ed25519, one session keypair per player | `core:crypto/ed25519` |
| Hash | SHA3-256 | `core:crypto/sha3` |
| Randomness | OS entropy | `core:crypto` |

### Cards and locks (M1)

Each card is a point derived by hashing `("ohsp/v1/card", session id, card id)` with SHA3-512 and mapping the
result onto the group (`ge_set_wide_bytes`). The deck is rejected if a card maps to the identity or two cards
collide. Cards are never encoded as `i·G`: with that encoding `k·(2G) = 2·(k·G)`, so one known card would
identify the others (test `b01`).

Locking multiplies a card by a secret non-zero key and unlocking multiplies by the key's inverse. Locks
commute, so the two players can remove their layers in either order. The standard library has no scalar
inversion, so `invert` computes `k^(q-2)` with `sc_square` and `sc_mul`. The exponent is public, so the
sequence of operations does not depend on the key.

## Milestones

- [x] M1: cards, lock and unlock in both orders
- [ ] M2: two independent contributions, each committed by hash before it is revealed
- [ ] M3: two-party shuffle, so neither player knows the final order
- [ ] M4: private draw and single-card reveal
- [ ] M7: audit that replays the hash-chained, signed transcript
- [ ] Cheat tests: modified card, duplicated card, wrong reveal, withheld secret, replay

Out of scope: nested transformation of hands, extended transcript binding, multiplayer, zero-knowledge proofs,
blockchain.

## Known limits and weaknesses

Kept up to date as we build.

- **Locks are deterministic.** The same key on the same card always gives the same point, so reusing one key
  across stages can link objects. Each key is meant for one shuffle and its own unlocks.
- **Unlocking works on any point.** Whoever holds a key can be asked to unlock anything, so requests must be
  checked before answering. The audit only sees afterwards.

## How AI tools were used

So far, Claude Code (Anthropic) wrote the test files (`tests/`) and the documentation (this README).
