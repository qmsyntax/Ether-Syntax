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
- **Not tested:** several MetaHumans at once, his clothes (he wears Epic's default T-shirt; a coat must be made), a packaged build, slower PCs, lines written while playing, hands on the controls.
- **Visible faults:** thin eyebrows, the shirt collar gaps at the neck, the other people are still plain mannequins.

## Run it
`Play Unreal Street.cmd`. WASD walk, Tab camera, E steps through the five conversation shots (the third is the face; he says his line), F1-F3 quality, Esc quits. Only his one line is spoken. The fight is separate: below.
Side by side with Godot: `pictures/godot-and-unreal.jpg` (`python compare.py`).
After a fresh clone: `bash setup.sh`. The man is not in git; make him with `bash ue.sh person`, `bash ue.sh py step4_online.py` (Epic's servers; opens Epic's sign-in page the first time), `bash ue.sh py step5_build.py`, `bash ue.sh speech`. He needs "MetaHuman Creator Core Data" from the Epic launcher. Without him a mannequin stands in. Pictures: `bash ue.sh shots high,street,over,orb`. Speed: `X=1920 Y=1080 bash ue.sh perf`.

## The test fight (2027-01-02)
**Question (Brent):** "build the test fight in Unreal, street level behind him ... I like the idea of it being first person though. Can we try both?"
**Play:** `Play Unreal Fight.cmd`. **V swaps over-the-shoulder and first person at any moment.** WASD, Shift sprint, Space dodge, left mouse fire, right mouse aim, R reload, Q Shove, F Weightless, H help, F1-F3 quality, Enter again, Esc quit.
Two waves: two guards and a bruiser; then three guards, two bruisers and a corporate orb that shields them (break it first; his powers ignore shields). The orb comments in subtitles.

### Findings
- One fight runs in both views, with the same rules and the same body. Third person uses the whole man; first person shows only his hands and the gun.
- Third person was the easier one to get right and shows him, the orb and (later) the companions. First person took most of the repair work: his own shirt kept covering the camera, so it is hidden there. A real first person needs its own arms with sleeves.
- **Not tested:** how it feels, which needs hands on the controls; difficulty for a person (a scripted player wins most fights and loses some); a gamepad; companions in the fight; a packaged build.
- **Visible faults:** bare arms in first person; enemies are painted template mannequins; no voice for the orb; sounds are made by `make_sounds.py` and are placeholders.

### Checks
`bash ue.sh fight <switches>` with `-fight` switches: `-view=first|third|swap -seed=N -bot` (plays itself), `-keys` (presses every key and checks what happened), `-perf`, `-pics=2,4,...`, `-still`. Film one: `bash film_fight.sh <seed>` -> `pictures/the-fight.mp4` (not in git).
Last run, 2027-01-02: keys 18 of 18; self-played fights won in first person (seed 2, 36 s, health 78) and swapping views (seed 1, 36 s, health 100); an earlier build's bot also lost one. First person sampled while firing, reloading, looking 50 degrees up and 35 down: nothing in the way. The ordinary street start still works.

| Fight, 1920 x 1080, RTX 4080 | High | Medium | Low |
|---|---|---|---|
| Third person | 107 fps | 131 | 188 |
| First person | 113 fps | 140 | 206 |

5 to 10 enemies alive; worst single frame 12.6 ms.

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
