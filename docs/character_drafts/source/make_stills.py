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
job(G(omu(),80,86,1.32,ox=0,oy=0),'di_marathon.png','0 0 160 160',288)
job(G(box(-32,-50,64,100,16,'#4487f5',r_(-32,-50,64,18,0,'#e9eef8')+r_(-32,32,64,18,0,'#e9eef8')+r_(-20,-20,13,36,6,'#a9cbff')+r_(20,-50,14,100,0,'#2c68d4','opacity=".35"'),9),80,82,1,r=12)+spark(134,36,.5)+spark(24,112,.36),'di_runner.png','0 0 160 160',288)
# 서빙 로봇의 테이블 표시 (칸 위, 가운데는 블록이 보이게 비운다): 기다림 · 요리 준비됨 · 다음
def cloth(a,b,op=1):
    n=10; w=20; c=''.join(r_(x*w,y*w,w,w,0,a if (x+y)%2 else b) for x in range(n) for y in range(n) if x in(0,n-1) or y in(0,n-1))
    return f'<g opacity="{op}">'+clip('<rect x="3" y="3" width="194" height="194" rx="24"/>',c)+R(3,3,194,194,24,'none',6)+R(20,20,160,160,14,'none',5)+'</g>'
def plate_top(full): return E(100,100,0,0,C)+G(E(0,10,40,10,'#ffffff',7)+(P('M-30,8 Q-29,-22 0,-24 Q29,-22 30,8Z','#e9eef8',7)+E(0,-28,5,5,'#ffd257',5)+L('M-16,-4 Q-14,-14 -4,-16','#ffffff',5) if full else ''),46,44,1.05)
job(cloth('#ffffff','#ef4458'),'mk_table_wait.png','0 0 200 200',192)
job(cloth('#ffd23f','#ef4458')+plate_top(True),'mk_table_ready.png','0 0 200 200',192)
job(cloth('#ffffff','#ef4458',.38),'mk_table_next.png','0 0 200 200',192)
json.dump(J,open('ex.json','w')); subprocess.run(['node','render.js','ex.json'],check=True)
for id in WHO:
    m=Image.open(f'po_{id}.png').convert('RGBA'); m=m.crop(m.getbbox()); k=242/max(m.size); m=m.resize((round(m.width*k),round(m.height*k)),Image.LANCZOS)
    o=Image.new('RGBA',(256,256)); o.paste(m,((256-m.width)//2,(256-m.height)//2)); print(id,save(o,RT+f'assets/characters/{id}/portrait.webp'))
for id in('artisan','navigator','marathon','runner'): save(Image.open(f'di_{id}.png').convert('RGBA').resize((144,144),Image.LANCZOS),RT+f'assets/characters/{id}/dish.webp')
os.makedirs(RT+'assets/ui/marks',exist_ok=True)
for k in('wait','ready','next'): Image.open(f'mk_table_{k}.png').convert('RGBA').save(RT+f'assets/ui/marks/table_{k}.png',optimize=True)
p=RT+'assets/effects/kitchen_bits.webp'; a=Image.open(p).convert('RGBA'); t=Image.open('bit_sushi.png').convert('RGBA').resize((128,128),Image.LANCZOS); a.paste(Image.new('RGBA',(128,128)),(3*128,2*128)); a.paste(t,(3*128,2*128)); print(os.path.getsize(p),save(a,p))
