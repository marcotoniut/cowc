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
| Signatures | ed25519, one session keypair per player | `core:crypto/ed25519` |
| Hash | SHA3-256 | `core:crypto/sha3` |
| Randomness | OS entropy | `core:crypto` |

### Card encoding

Card `i` is currently the point `i·G`, where `G` is the ristretto255 generator. Index 0 is not used, because
`0·G` is the identity element. This encoding is temporary: the design notes in `docs/` rule it out.

## Milestones

- [ ] M1: encrypt and decrypt a card
- [ ] M2: two independent contributions, each committed by hash before it is revealed
- [ ] M3: two-party shuffle, so neither player knows the final order
- [ ] M4: private draw and single-card reveal
- [ ] M7: audit that replays the hash-chained, signed transcript
- [ ] Cheat tests: modified card, duplicated card, wrong reveal, withheld secret, replay

Out of scope: nested transformation of hands, extended transcript binding, multiplayer, zero-knowledge proofs,
blockchain.

## Known limits and weaknesses

Kept up to date as we build.
