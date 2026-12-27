# 움직임을 시트(webp)로 묶고 스킨 리소스의 숫자를 고친다. python3 make_sheets.py [id …] 뒤에 make_stills.py, 그다음 godot --import
import sys,re,os,io
from anim import *
from PIL import Image
import numpy as np
RT=os.environ.get('GAME_ROOT') or os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../..'))+'/'
W_,H_=int(VB[2]*SC),int(VB[3]*SC); FX,FY=(100-VB[0])*SC,(200-VB[1])*SC
CORE={'wall':(0,4),'sewer':(0,4),'alchemist':(0,10),'navigator':(0,2),'artisan':(0,6),'retro':(0,0),'runner':(0,4),'marathon':(0,4)}
def save(im,p):
    best=None
    for kw in(dict(lossless=True,quality=100),dict(quality=90,alpha_quality=95)):
        b=io.BytesIO(); im.save(b,'WEBP',method=6,**kw)
        if best is None or b.tell()<best.tell(): best=b
    open(p,'wb').write(best.getvalue()); return best.tell()
def cut(id,m):
    n=IDLE_LOOP.get(id,16) if m=='idle' else N[m]; im=Image.open(f'an_{id}_{m}.png').convert('RGBA'); return [im.crop((i%8*W_,i//8*H_,(i%8+1)*W_,(i//8+1)*H_)) for i in range(n)]
def grid(fs):
    bs=[f.getbbox() for f in fs]; b=(min(x[0] for x in bs)-1,min(x[1] for x in bs)-1,max(x[2] for x in bs)+1,max(x[3] for x in bs)+1); w,h=b[2]-b[0],b[3]-b[1]; c=max(1,min(len(fs),2048//w,round((len(fs)*h/w)**.5)+1))
    o=Image.new('RGBA',(w*c,h*-(-len(fs)//c)))
    for i,f in enumerate(fs): o.paste(f.crop(b),(i%c*w,i//c*h))
    return o,f'frame_size = Vector2({w}, {h})\ncolumns = {c}\noffset = Vector2({b[0]-FX:g}, {b[1]-FY:g})',(b[0]+1-FX,b[1]+1-FY,w-2,h-2)
def shelf(fs):
    it=[]; 
    for i,f in enumerate(fs): b=f.getbbox(); it.append((i,b,f.crop(b)))
    MW=1500; x=y=rowh=0; pos={}; 
    for i,b,im in sorted(it,key=lambda t:-t[2].height):
        if x+im.width>MW: x=0; y+=rowh+2; rowh=0
        pos[i]=(x,y); x+=im.width+2; rowh=max(rowh,im.height)
    o=Image.new('RGBA',(max(pos[i][0]+im.width for i,_,im in it),y+rowh)); r=[]
    for i,b,im in it: o.paste(im,pos[i]); r+=[*pos[i],im.width,im.height,b[0],b[1]]
    return o,f'regions = PackedInt32Array({", ".join(map(str,r))})\noffset = Vector2({-FX:g}, {-FY:g})'
def build(id):
    d=RT+f'assets/characters/{id}/'; p=RT+f'resources/skins/{id}.tres'; s=open(p,encoding='utf-8').read(); sz=[]
    for m,nm in(('idle','idle'),('match','match'),('ability','ability')):
        fs=cut(id,m)
        if m=='ability': im,t=shelf(fs)
        else:
            im,t,b=grid(fs)
            if m=='idle': body=b
        sz.append((im.size,save(im,d+nm+'.webp')//1024))
        loop=id in IDLE_LOOP
        head=f'script = ExtResource("s_anim")\ntexture = ExtResource("t_{nm}")\nframe_count = {len(fs)}\nfps = {12.0 if m=="idle" and loop else 10.0 if m=="idle" else 30.0}\n'+(('loops = true\n' if loop else 'ping_pong = true\n') if m=='idle' else '')
        s,k=re.subn(r'(\[sub_resource type="Resource" id="%s"\]\n).*?\n\n'%nm,lambda q:q[1]+head+t+'\n\n',s,flags=re.S); assert k==1
    l,tp=CORE[id]; s=re.sub(r'^body = .*$','body = Rect2(%g, %g, %g, %g)'%body,s,flags=re.M); s=re.sub(r'^max_scale = .*\n','',s,flags=re.M)
    s,k=re.subn(r'^core = .*$','core = Rect2(-75, %g, 150, %g)\nmax_scale = 0.69'%(-(200-tp)*.75,(200-tp)*.75),s,flags=re.M); assert k==1
    open(p,'w',encoding='utf-8').write(s); print(id,sz,'body',body)
if __name__=='__main__':
    ids=sys.argv[1:] or list(WHO); render(ids)
    for i in ids: build(i)
