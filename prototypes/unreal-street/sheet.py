from PIL import Image; import glob
f=sorted(glob.glob('shots/*.png')); s=Image.new('RGB',(1610,455*((len(f)+1)//2)))
for i,k in enumerate(f): s.paste(Image.open(k).convert('RGB').resize((800,450),Image.LANCZOS),(i%2*805,i//2*455))
s.save('shots/_sheet.jpg',quality=90)
