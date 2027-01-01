# Rune physics lab (prototype)

**Status: in progress** (2027-01-01). Throwaway: nothing in `game/` may use it.

**Question.** Brent wants runes that allow endless novel constructions from an underlying physics the player
discovers, not a lexicon and not hand-written effects (today: 262 runes, 237 different effect lists). Can a few
laws do it without turning to mush?

**Run.** Open `index.html` in a browser to play. `bash sweep.sh` runs every check in headless Edge (about 3 s);
the last run is `results.txt`. `expectations.js` was committed before `physics.js` existed. Do not edit a prediction
to make it pass.

**How it works.** A skill is a packet of ether (amount, size, heat, motion, pressure, strain, field, and the
affinity's place on the game's five axes). 12 universal runes and 4 affinities push on it in order. `physics.js` may not
know any combination. Results are read off the packet at the end. Energy is ledgered and checked.

## Findings so far
- 14 of 17 predictions hold; friction, lurch, tether, compression and backdraft come out unprompted.
  Failing: Tension (Bind, Hold stores nothing); "Loose first means nothing explodes" (sealed fire is still a bomb, so
  Claude's claim was wrong); one measure of water does not conduct lightning better (it takes three).
- Changed after the first sweep: an energy leak was fixed, Contract now meets resistance, and added ether now takes up
  room. That last one made Steam pass and Conduct fail. No prediction was edited.
- Energy is conserved to 1e-14 over 279,620 skills. That bounds power: best skill up to 4 runes is about 4.5x the median per rune.
- The game's five affinity axes cannot tell fire from lightning. A sixth, `charge`, was added for the prototype.
- Different results: 590 at 3 runes, 7,188 seen in all, with new ones still turning up at 15. A "result" is how it is
  delivered + body + count + effects, so many are near neighbours. Effective number (by how evenly they are spread):
  149 at 3 runes, 676 at 15.
- Order changes the result in 41% of three-verb sets and 83% of five-verb sets.
- Wavering tipping points (5% per cast) leave 80% of three-rune skills steady and about 8% wild.
- Weak spots: Hold and Order often change nothing visible on their own; stacking Contract still concentrates power
  (peak 16 at 3 runes, about 60 at 15); vitality, mind and light barely matter with these four cores.

## Not tested
Whether it is fun, whether a player can work the laws out, anything in Godot, more than 4 affinities, balance.
