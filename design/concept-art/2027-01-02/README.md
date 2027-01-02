# Concept sketches, 2027-01-02

Mood exploration for the Syntactor story. Not game assets and nothing here is approved. Made on Brent's own ComfyUI
(Z-Image-Turbo) with `tools/concept/concept_art.py`; prompts in `tools/concept/concept_prompts.json` (some were reworded
between takes, so the kept images will not all reproduce exactly). No franchise, artist or real person was named.

11-15: second pass after Brent: "more grungy ... really Blade Runner-esque" and "the eye needs to be digital too". Style `style_grunge`.

16: the same market on Chroma1-HD (`--model=chroma`, about 90 s an image): the closest yet to the look Brent asked for.

## companions/
The four allies (Brent, 2027-01-02). `punk-APPROVED.jpg`: picked by Brent ("Thats good concept save that one off"). Made with
`python tools/concept/concept_art.py <out> --model=chroma --only=21-punk --seeds=1 --style=style_cast --size=832x1216 --negative=negative_cast`.
`big-man-APPROVED.jpg`: picked by Brent ("This is good for the guy"). Same command with `--only=32b-mechanic-doorway --style=style_pick`.
`options-hacker.jpg`, `options-healer.jpg`: six variations each on the directions Brent picked (hacker 1, healer 3); waiting for a pick. Made on
Z-Image (`--only=50a-hacker,...,51f-healer --seeds=1 --style=style_any --size=832x1216`), then `tools/concept/grade.py` for the men's teal and amber light.
Repainting them in Chroma was tried and dropped: it kept the picture but made the faces worse.
`options-hacker-more-tech.jpg`, `options-nurse.jpg`: next round after Brent ("Add more tech to hacker and healer should be a nurse...but 50s style maybe?"),
scenes 60a-61f, same settings. Waiting for a pick.
Brent then picked hacker A of `options-hacker-more-tech.jpg` ("but more tech and humanoid drone") and dropped the nurse ("off the rails ... Greenfield on healer").
`options-hacker-drone.jpg`, `options-healer-restart.jpg`: scenes 70a-71f, same settings. Waiting for a pick.
`healer-APPROVED.jpg`: picked by Brent ("E for healer...you nailed it"), scene 71e-healer, seed 1, then `grade.py`.
Hacker: Brent picked D of `options-hacker-drone.jpg` but the monocle is out ("needs to be a higher tech looking eye piece"). `hacker-base-D.png` is that picture
before grading; `tools/concept/inpaint.py` changes only the eye (`options-hacker-eyepiece.jpg`). `options-hacker-summoner.jpg`: scenes 72a-72f. Waiting for a pick.
Brent picked eyepiece 4, the visor ("but it needs to be kind of transparent and have a [bit] of a hud"). `options-hacker-visor.jpg` and `options-hacker-visor-full.jpg`:
`inpaint.py` on `hacker-base-D.png`, crop 240,280,600,640, mask 330,412,494,484, seeds 7 12 23 31 44 58 (1-6), then `grade.py`. Waiting for a pick.
`hacker-APPROVED.jpg`: visor 6 of `options-hacker-visor.jpg`, picked by Brent.
Big man: now the melee tank with mechanical arms from the mines. Small arms were refused ("too small and look like prosthetics ... big and strong and industrial...like mining equipment").
Brent likes D, E and F (`options-big-man-machine-arms.jpg`; ungraded `big-man-arms-D/E/F.png`): `inpaint.py` on a wider canvas, chest repainted afterwards. His face there is new, not the one in `big-man-APPROVED.jpg`.
Thief (the punk): `options-thief-arm-and-eye.jpg` = `inpaint.py` on `punk-APPROVED.jpg`, arm then eye; `options-thief-in-action.jpg` = scenes 80a-80f.
Healer: `options-healer-in-action.jpg` = scenes 90a-90f. All waiting for a pick.

Brent's picks after that round: big man F = `big-man-tank-APPROVED.jpg` (locked; replaces `big-man-APPROVED.jpg`), healer A = `healer-main-APPROVED.jpg`. Brent refused both thief sheets ("not good. Redo it").
Thief redo, waiting for a pick: `options-thief-redo.jpg`, singles `thief-redo-A..H.jpg`. Scenes 92a-92f; A-E Z-Image (graded), F-H Chroma (`--style=style_pick`, not graded).
C's see-through half was made with `tools/concept/vanish.py`. Scenes 91a-91f were too cheerful and were not shown.

Brent on the redo: likes B's cybernetic glove, but "the design has drifted". So the glove went onto `punk-APPROVED.jpg` itself (`inpaint.py`; face and upper jacket untouched):
`options-thief-glove.jpg`, singles `thief-glove-A..F.jpg`. A (seed 24) and B (seed 31) raise the arm: crop 0,400,760,1160, strength 1.0. C-F change only the hand (crop 0,740,440,1180, seeds 11-14);
D-F then had the street behind the hand filled in by `tools/concept/thief_glove_cleanup.py` (one-off: its glove outlines fit these pictures only). New Chroma poses (93a-93c) drifted again and were not shown.

`thief-APPROVED.jpg`: A of `options-thief-glove.jpg`, picked by Brent ("A is good. That will work for now").
Brent: "let's try varrying the races of each." `options-heritage-<hacker|healer|bigman|thief>.jpg`, singles in `heritage/`; the approved originals stay as they are. Waiting for a pick.
Made with `tools/concept/heritage.py` (repaints the head of the approved picture, then darkens the other bare skin to match). Strength and seed of each, 1-6:
hacker .76/31 .76/32 .76/33 .84/44 .84/45 .84/46; healer .76/31 .76/32 .76/33 .8/74 .76/35 .76/36; big man .76/31-36; thief .84/101 .84/102 .8/93 .84/104 .78/113 .78/121.

Brent: "Keep them all saved off...we will decide later." `heritage/` holds seven per character: 0 = the approved original, 1-6 = the versions. Delete none.

## backstreet/
Brent: "let's do backstreet now...give me some sketches" (may have meant backstory; both were done). `options-backstreet.jpg`, singles A-F. Waiting for a reaction.
`concept_art.py <out> --only=95a-street,... --style=style_street --size=1344x768`, then `grade.py`. Seeds: A-D 1, E 6 (`--style=style_rooftop`), F 2.
