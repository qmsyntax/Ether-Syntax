# Neon street in Unreal: the same test, to compare engines

**Question (Brent, 2027-01-02):** should the game move to Unreal, mainly for its people?
**Test:** the Godot street (`prototypes/neon-street`) rebuilt in Unreal 5.7.4 with the same pictures, layout and cameras; then one MetaHuman close-up with hair, blinking, expressions and a speaking mouth.
**Status:** street done and measured. The person is waiting on Epic's "MetaHuman Creator Core Data" (a launcher option) and Brent's Epic sign-in. No verdict yet.

## Run it
`Play Unreal Street.cmd`. WASD walk, Tab camera, E steps through the four conversation shots, F1-F3 quality, Esc quits. There is no fight, and the lines are not in this version.
Side by side with Godot: `pictures/godot-and-unreal.jpg` (`python compare.py`).
After a fresh clone: `bash setup.sh`. Pictures: `bash ue.sh shots high,street,over,orb`. Speed: `X=1920 Y=1080 bash ue.sh perf`.

## Speed so far (RTX 4080, 1920 x 1080; same PC, same street)
| View | Unreal high | Godot high | Unreal medium | Godot medium | Unreal low | Godot low |
|---|---|---|---|---|---|---|
| From above | 103 fps | 218 | 198 | 330 | 307 | 373 |
| Street level | 101 fps | 178 | 172 | 275 | 274 | 324 |
| Conversation | 97 fps | 179 | 170 | 276 | 272 | 337 |

Not a perfect match: Unreal runs in its uncooked development mode (a finished build is faster), its high setting does bounced light that the Godot street does not, and its people are simple stand-ins where Godot's are dressed characters. MetaHumans will cost more.

## Notes
- The whole street was carried over as code and scripts; no hand work in the editor was needed.
- People are Epic's template mannequins, painted one colour.
- Rain and steam are simple planes moved by their material, not Unreal's particle system.
