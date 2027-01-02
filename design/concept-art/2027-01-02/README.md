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
The tech and the healer are still being tried (`style_pick` in the prompts file: his framing and light).
