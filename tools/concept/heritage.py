"""The same character, pose, clothes and light with another heritage: repaints the head (Z-Image, through inpaint.py), then tones the skin elsewhere to match.
python heritage.py <out dir> <who> <number,...> [strength] [seed]"""
import subprocess, sys
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
C = Path('design/concept-art/2027-01-02/companions'); HERE = Path(__file__).parent
END = ' Gritty 1980s science fiction film still, 35mm film grain, teal haze behind, strong warm amber light on the skin from the side, deep shadow, natural skin texture, sharp detail.'
WHO = {  # picture, crop, outline of the head, words round the heritage, then (words, hair) each
 'hacker': ('hacker-APPROVED.jpg', '200,250,660,710', '330,330,400,305,470,318,515,370,545,470,550,600,500,640,440,700,400,690,385,600,300,640,295,480,305,390',
   'Close portrait of an attractive {} adult woman of twenty-nine, sly closed-mouth smile, her cheek resting on her fist in a black fingerless glove, dark red lipstick, {}, one side of her head shaved short with a small circuit tattoo, wearing a clear glass wraparound visor over her eyes with thin glowing amber readout lines and a little blue, earpiece wire, black bomber jacket, black crew-neck top, a rusted robot behind her.',
   [('Black', 'deep brown skin, long black locs with a few blue ones'), ('Korean', 'long straight black hair with blue ends'), ('Indian', 'brown skin, long thick black wavy hair with blue streaks'),
    ('Indigenous Mexican Zapotec', 'brown skin, broad cheekbones, long straight dark brown hair with blue streaks'), ('Persian', 'olive skin, strong dark brows, long dark curly hair with blue streaks'), ('Samoan Polynesian', 'rich brown skin, full face, broad nose, long thick black curly hair with blue streaks')]),
 'healer': ('healer-main-APPROVED.jpg', '230,110,690,570', '400,145,470,145,530,200,555,300,565,420,565,595,520,590,500,430,470,440,430,440,390,420,345,350,345,230',
   'Close portrait of a pretty, petite {} adult woman of thirty with a soft smooth face, looking down at her work, calm and focused, {}, wet from the rain, faded teal wool dress with a collar, leather harness straps, plait dark to its tip.',
   [('Black', 'rich dark brown skin, natural curly black hair in a loose side plait coming undone'), ('Japanese', 'black hair in a loose side plait coming undone'), ('Indian', 'brown skin, dark hair in a loose side plait coming undone'),
    ('Afro-Colombian', 'light brown skin, dark brown hair in a loose side plait coming undone'), ('Lebanese', 'olive skin, dark curly hair in a loose side plait coming undone'), ('Filipino', 'light brown skin, black hair in a loose side plait coming undone')]),
 'bigman': ('big-man-tank-APPROVED.jpg', '450,20,870,440', '575,120,600,70,650,55,705,70,735,120,742,200,770,225,748,270,705,300,620,300,590,262,545,245,552,215,580,200',
   'Close portrait of a huge, burly {} man of fifty-five, {}, weathered scarred face, stern steady eyes, thick neck rising out of a heavy riveted steel collar of mining armour.',
   [('Black', 'dark brown skin, bald head, full thick beard with grey in it'), ('Samoan', 'brown skin, bald head, full thick dark beard with grey in it'), ('Mongolian', 'weather-beaten tan skin, shaved head, long black and grey moustache and beard'),
    ('Mexican', 'tan skin, bald head, thick black and grey moustache and beard'), ('Punjabi', 'brown skin, bald head, big full black and grey beard'), ('Turkish', 'olive skin, bald head, heavy brows, big full black and grey beard')]),
 'thief': ('thief-APPROVED.jpg', '220,10,660,450', '328,195,352,140,400,112,470,118,515,150,528,190,552,190,552,290,522,320,500,375,485,425,372,415,362,375,385,345,362,310,328,295',
   'Close portrait of a lean, hard-faced {} adult man of thirty-two, head lowered, sly knowing look up from under dark brows, {}, a tall black mohawk with shaved sides, one short flat bar of black paint on each cheekbone below the eye, one single thin wooden toothpick held between his closed lips, stubble, studded leather jacket collar, beaded neck scarf.',
   [('Black West African', 'very dark brown skin, broad nose, full lips'), ('Korean', 'light skin, high flat cheekbones, narrow monolid eyes'), ('South Indian Tamil', 'dark brown skin, large dark eyes, thick moustache'),
    ('Afro-Puerto Rican', 'light brown skin, freckles, broad nose'), ('Moroccan Berber', 'olive skin, long hooked nose, green eyes, short beard'), ('Native American', 'copper brown smooth unlined skin, handsome, high cheekbones, strong straight nose, clean-shaven, ears bare, sides of the head shaved clean')]),
}
SKIN = {  # outlines of the other bare skin (True: only the warm pixels in it)
 'hacker': [(True, (290, 560, 400, 560, 400, 760, 290, 760)), (True, (400, 585, 490, 585, 490, 720, 400, 720)), (True, (395, 870, 590, 870, 590, 1115, 395, 1115))],
 'healer': [(True, (265, 680, 385, 680, 400, 840, 300, 850)), (True, (515, 680, 612, 680, 612, 830, 515, 830)), (False, (612, 690, 630, 668, 670, 660, 705, 685, 712, 740, 690, 800, 625, 815, 606, 750)), (True, (425, 400, 500, 400, 490, 560, 445, 560))],
 'bigman': [(True, (540, 190, 800, 190, 800, 300, 540, 300))],
 'thief': [(True, (180, 720, 320, 720, 320, 870, 180, 870))]}

DEPTH = [('deep brown', .5), ('dark brown', .5), ('rich brown', .62), ('light brown', .78), ('olive brown', .74), ('copper brown', .72), ('brown skin', .62), ('tan', .84), ('olive', .84)]

def tone(before, after, who, words):
    """Darken the rest of the bare skin to go with the new face."""
    a, b = np.asarray(Image.open(before).convert('RGB'), float), np.asarray(Image.open(after).convert('RGB'), float); parts = SKIN[who]
    d = next((v for k, v in DEPTH if k in words), 1); ratio = np.array([d, d ** 1.1, d ** 1.2])
    same = (np.abs(a - b).max(2) < 3).astype(float); m = np.zeros(a.shape[:2])
    for warm, pts in parts:
        k = Image.new('L', (a.shape[1], a.shape[0])); ImageDraw.Draw(k).polygon(pts, fill=255); k = np.asarray(k.filter(ImageFilter.GaussianBlur(4)), float) / 255
        m = np.maximum(m, k * (np.clip((a[..., 0] - a[..., 2]) / 22, 0, 1) if warm else 1))
    m = np.asarray(Image.fromarray((m * same * 255).astype('uint8')).filter(ImageFilter.GaussianBlur(2)), float)[..., None] / 255
    Image.fromarray(np.clip(b * (1 - m) + b * ratio * m, 0, 255).astype('uint8')).save(after); print(who, after.name, ratio.round(2))

if __name__ == '__main__':
    out, who, nums = Path(sys.argv[1]), sys.argv[2], sys.argv[3].split(','); out.mkdir(parents=True, exist_ok=True)
    k = sys.argv[4] if len(sys.argv) > 4 else '.76'; seed = sys.argv[5] if len(sys.argv) > 5 else '7'; pic, crop, mask, text, kinds = WHO[who]
    for i in nums:
        to = out / f'{who}-{i}-{k}-{seed}.png'; subprocess.run([sys.executable, str(HERE / 'inpaint.py'), str(C / pic), str(to), crop, mask, seed, text.format(*kinds[int(i) - 1]) + END, k, '1.3'], check=True); tone(C / pic, to, who, kinds[int(i) - 1][1])
