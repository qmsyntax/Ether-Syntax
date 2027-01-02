import sys
import numpy as np
from PIL import Image,ImageDraw,ImageFilter
S=sys.argv[1]; O=np.asarray(Image.open('design/concept-art/2027-01-02/companions/punk-APPROVED.jpg').convert('RGB'),float)
H,W=O.shape[:2]
def poly(p,f):
    m=Image.new('L',(W,H)); ImageDraw.Draw(m).polygon(p,fill=255); return np.asarray(m.filter(ImageFilter.GaussianBlur(f)),float)[...,None]/255
def blur(a,r):
    x=np.arange(-3*r,3*r+1); g=np.exp(-x*x/(2*r*r)); g/=g.sum(); a=a[640:1216,0:420]; n=len(g)//2
    def run(v,ax): return np.apply_along_axis(lambda c: np.convolve(np.pad(c,n,mode='edge'),g,'valid'),ax,v)
    o=np.zeros((H,W,a.shape[2])); o[640:1216,0:420]=run(run(a,0),1); return o
# street behind his hand, without the hand: filled in from the haze round it
hole=(poly([(100,740),(215,740),(212,960),(218,1075),(170,1125),(108,1100),(78,1015),(88,930)],0)>.5).astype(float)
know=1-hole; know[:, 212:]=0; fill=np.zeros_like(O); w=np.zeros((H,W,1))
for r in (6,14,30,60):
    b=blur(O*know,r); n=blur(know,r); t=np.clip(n*4,0,1)*(1-w); fill+=t*b/np.maximum(n,1e-4); w+=t
fill/=np.maximum(w,1e-4); fill+=np.random.default_rng(1).normal(0,2.2,(H,W,1))
k=np.asarray(Image.fromarray((hole[...,0]*255).astype('uint8')).filter(ImageFilter.GaussianBlur(4)),float)[...,None]/255
plate=O*(1-k)+fill*k
G={'b':[(718,960),(820,955),(822,1040),(840,1060),(838,1130),(850,1240),(825,1248),(790,1225),(742,1180),(730,1090),(718,1040)],
   'c':[(1268,960),(1362,955),(1366,1018),(1402,1060),(1385,1095),(1374,1130),(1400,1215),(1352,1218),(1288,1160),(1274,1085),(1274,1000)],
   'd':[(1822,960),(1940,955),(1944,1050),(1954,1110),(1972,1230),(1950,1300),(1900,1278),(1846,1235),(1828,1165),(1828,1060),(1800,1040),(1794,1012),(1818,1000)]}
for j,(key,p) in enumerate(G.items(),1):
    q=[((x-560*j)/1.2727,740+(y-830)/1.2727) for x,y in p]; A=np.asarray(Image.open(f'{S}/{key}.png').convert('RGB'),float)
    g=poly(q,1.6); out=plate*(1-g)+A*g; keep=np.clip((866-np.mgrid[0:H,0:W][0])/22,0,1)[...,None]*(1-g)+g*(np.mgrid[0:H,0:W][0]<848)[...,None]  # his forearm stays as it was
    out=O*keep+out*(1-keep); Image.fromarray(np.clip(out,0,255).astype('uint8')).save(f'{S}/{key}2.png')
I=Image.new('RGB',(4*640,960))
for i,k in enumerate(('a','b2','c2','d2')): I.paste(Image.open(f'{S}/{k}.png').convert('RGB').crop((0,700,320,1180)).resize((640,960),Image.LANCZOS),(i*640,0))
I.save(S+'/_b.jpg',quality=92)
