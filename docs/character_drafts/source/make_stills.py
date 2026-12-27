# 초상화 · 완성 요리 · 판 위 접시 조각
from anim import *; from PIL import Image; import io,os
from make_sheets import save,RT
J=[]
def job(b,out,vb,px): J.append(dict(svg=f'<svg xmlns="http://www.w3.org/2000/svg" width="{px}" height="{px}" viewBox="{vb}">{b}</svg>',out=out,w=px,h=px))
for id in WHO: job(WHO[id]('idle',2 if id=='navigator' else 0,36 if id=='navigator' else 16),f'po_{id}.png','-60 -60 320 320',768)
bon=R(26,40,108,92,24,'#6b3320',9)+r_(31,108,98,19,12,'#4c2418')+L('M52,84 L92,52 M66,104 L112,66','#c98a62',9)+L('M42,72 Q44,56 58,54','#a5673f',8)
job(bon,'di_artisan.png','0 0 160 160',288)
sus=E(80,112,66,19,'#ffc93c',9)+E(80,108,48,10,'#fff0b8')+G(salmon(0,0,62,30),35,46,1.45)
job(sus,'di_navigator.png','0 0 160 160',288)
job(sus,'bit_sushi.png','2 12 156 156',256)
json.dump(J,open('ex.json','w')); subprocess.run(['node','render.js','ex.json'],check=True)
for id in WHO:
    m=Image.open(f'po_{id}.png').convert('RGBA'); m=m.crop(m.getbbox()); k=242/max(m.size); m=m.resize((round(m.width*k),round(m.height*k)),Image.LANCZOS)
    o=Image.new('RGBA',(256,256)); o.paste(m,((256-m.width)//2,(256-m.height)//2)); print(id,save(o,RT+f'assets/characters/{id}/portrait.webp'))
for id in('artisan','navigator'): save(Image.open(f'di_{id}.png').convert('RGBA').resize((144,144),Image.LANCZOS),RT+f'assets/characters/{id}/dish.webp')
p=RT+'assets/effects/kitchen_bits.webp'; a=Image.open(p).convert('RGBA'); t=Image.open('bit_sushi.png').convert('RGBA').resize((128,128),Image.LANCZOS); a.paste(Image.new('RGBA',(128,128)),(3*128,2*128)); a.paste(t,(3*128,2*128)); print(os.path.getsize(p),save(a,p))
