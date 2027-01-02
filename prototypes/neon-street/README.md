# Neon street: can Godot carry the new look?

**Question (Brent, 2027-01-02):** is Godot still the right engine for the tech noir city?
**Test:** one rainy market street aimed at `design/concept-art/2027-01-02/16-market-film-look.jpg`, with a fight seen from above and a conversation at street level. Judged on mood and on speed.
**Status:** built and measured; Brent's verdict pending. Throwaway: nothing in `game/` uses it or was changed for it.

## Run it
- Play: double-click `Play Test Street.cmd` (full screen, Esc quits). E talk, WASD walk, mouse aim, left click strike, right click fire, Space dodge, Tab camera, F1-F3 quality, H hide text. The fight starts about 25 m down the street.
- After a fresh clone: `bash setup.sh` first (borrows the game's characters; they are not committed twice).
- `bash sheet.sh high,street,talk,fight` takes pictures; `bash run.sh --perf [--q=1,2,3] [--m=high,street,talk,fight]` measures; `--bot` plays it through; `--keys` does the same with real key and mouse events.

## Findings
**Look: yes.** Shafts through fog, a lit screen at the end of the street, neon on wet ground, rain rings, steam, depth of field and film grain all run live in the standard engine, with no add-ons. His dot-matrix face is drawn live, so it can show any expression.

**Speed (measured, RTX 4080, 1920 x 1080):**

| View | High | Medium | Low |
|---|---|---|---|
| From above | 218 fps, GPU 4.3 ms | 330 fps | 373 fps |
| Street level | 178 fps, GPU 5.2 ms | 275 fps | 324 fps |
| Conversation | 179 fps, GPU 5.3 ms | 276 fps | 337 fps |
| Fight, constant fire | 253 fps, GPU 3.6 ms | 283 fps | 375 fps |

The budget is 16.6 ms. A processor's built-in graphics (AMD Radeon) at 1280 x 720 on low: 19-21 fps, so that is below what this look can support. A mid-range card (RTX 3060 class) should hold 60 on high or medium; that is an estimate, not measured.

**Weak spots**
- People. Hair is a solid cap, faces cannot move (no jaw or expressions), and the coat is a game garment with its collar reshaped. This is art and rigging work in any engine, and the biggest cost of street-level conversations.
- Street level draws about 2,680 objects a frame on high, over our 2,000 budget. It is fast here, but a real city needs merging and hiding of what is out of sight.
- One 42 ms stutter on the first fire bolt, cause not found. The effects are already drawn once at load.
- One street, 20 passers-by. It says nothing about loading a whole city.

**Not tested:** whether it feels good (Brent), other graphics cards, 1440p or 4K, sound (there is none), long sessions. The conversation is written lines, not a language model.

## Made of
Building fronts, posters and the screen pictures: generated on Brent's ComfyUI by `make_textures.py`. Signs: drawn by the same script. Characters: the game's. Everything else is code in `street/`.
