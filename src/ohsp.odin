// Optimistic hidden-state protocol over ristretto255.
// Plan (pseudocode, not implemented yet):
//
// >cards
// card(id)           = hash the id into a point (never i·G)
// lock(key, card)    = key · card
// unlock(key, card)  = key⁻¹ · card            // key⁻¹ = key^(q-2), not in the stdlib
//
// >start
// each player picks: a secret key, a secret shuffle order, a salt
// each player publishes hash(key, order, salt)   // locked in, can't change later
//
// >shuffle
// deck = card(1..6)
// Alice: lock every card with her key, shuffle
// Bob:   lock every card with his key, shuffle
//        // every card is now locked twice, nobody knows the order
//
// >draw (Alice draws)
// Alice: "give me slot 3"
// Bob:   is it really her turn? is slot 3 still free? is it the right card?
//        if yes: removes his lock, sends it back
// Alice: removes her lock -> sees her card, alone
//
// >play
// each player: hash(chosen card, salt) -> sent
// then both reveal -> higher card wins
//
// >audit (once it's over)
// everyone reveals their key, shuffle order and salt
// replay everything: do the hashes match? the shuffles? the draws? the played cards?
// -> "Alice wins" or "Bob cheated here" or "not enough proof"
