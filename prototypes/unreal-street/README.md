# Neon street in Unreal: the same test, to compare engines

**Question (Brent, 2027-01-02):** should the game move to Unreal, mainly for its people?
**Test:** the Godot street (`prototypes/neon-street`) rebuilt in Unreal 5.7.4 with the same pictures, layout and cameras; then one MetaHuman close-up with hair, blinking, expressions and a speaking mouth.
**Status:** test done, 2027-01-02. The engine decision is Brent's.

## Findings
- **People: Unreal wins clearly.** One MetaHuman with strand hair, stubble, teeth and blinks, whose face was driven from a sound file on this PC in 4 seconds. Side by side: `pictures/people-godot-and-unreal.jpg`; still: `pictures/he-speaks.jpg`; video: `bash film.sh` -> `pictures/he-speaks.mp4` (not in git).
- **Mouth follows the voice:** jaw opening against loudness correlates 0.58 with no delay, and 0.00 with the sound shifted half the line (`py/check_speech.py`). The solver did not blink for this voice; the seven blinks are added in `py/step6_speech.py`.
- **Street: close.** Godot's street already held up; Godot is faster on it (table below).
- **Cost of the person: small.** 94 fps at high with his face filling the screen.
- **Working in it:** everything was done from scripts, no hand work in the editor. Assembling a person takes about 2 minutes; the rig and skin come from Epic's servers and need a signed-in Epic account.
- **Not tested:** several MetaHumans at once, his clothes (he wears Epic's default T-shirt; a coat must be made), a fight, a packaged build, slower PCs, lines written while playing, hands on the controls.
- **Visible faults:** thin eyebrows, the shirt collar gaps at the neck, the other people are still plain mannequins.

## Run it
`Play Unreal Street.cmd`. WASD walk, Tab camera, E steps through the five conversation shots (the third is the face; he says his line), F1-F3 quality, Esc quits. There is no fight, and only his one line is spoken.
Side by side with Godot: `pictures/godot-and-unreal.jpg` (`python compare.py`).
After a fresh clone: `bash setup.sh`. The man is not in git; make him with `bash ue.sh person`, `bash ue.sh py step4_online.py` (Epic's servers; opens Epic's sign-in page the first time), `bash ue.sh py step5_build.py`, `bash ue.sh speech`. He needs "MetaHuman Creator Core Data" from the Epic launcher. Without him a mannequin stands in. Pictures: `bash ue.sh shots high,street,over,orb`. Speed: `X=1920 Y=1080 bash ue.sh perf`.

## Speed (RTX 4080, 1920 x 1080; same PC, same street; Unreal measured with the MetaHuman in it)
| View | Unreal high | Godot high | Unreal medium | Godot medium | Unreal low | Godot low |
|---|---|---|---|---|---|---|
| From above | 104 fps | 218 | 198 | 330 | 306 | 373 |
| Street level | 94 fps | 178 | 146 | 275 | 269 | 324 |
| Conversation | 90 fps | 179 | 145 | 276 | 263 | 337 |
| His face, close | 94 fps | - | 153 | - | 285 | - |

Worst single frame at high: 12.9 ms; one 21.1 ms frame at low.
Not a perfect match: Unreal runs in its uncooked development mode (a finished build is faster), its high setting does bounced light that the Godot street does not, and its people are simple stand-ins where Godot's are dressed characters.

## Notes
- The whole street was carried over as code and scripts; no hand work in the editor was needed.
- The passers-by are Epic's template mannequins, painted one colour.
- Rain and steam are simple planes moved by their material, not Unreal's particle system.
- The voice in `voice/line.wav` is Windows' built-in one, a placeholder to test the mouth.
