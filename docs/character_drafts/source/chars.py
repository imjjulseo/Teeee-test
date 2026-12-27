import json,subprocess,math
# 칸 하나 = 200x200, 그림 좌표 0~200 (바깥 여백 60)
O='#2b2238'; C='#fbf0dc'; CS='#e2cfa9'
def R(x,y,w,h,r,f,sw=8,ex=''): return f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{r}" fill="{f}" stroke="{O}" stroke-width="{sw}" {ex}/>'
def r_(x,y,w,h,r,f,ex=''): return f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{r}" fill="{f}" {ex}/>'
def P(d,f,sw=8,ex=''): return f'<path d="{d}" fill="{f}" stroke="{O}" stroke-width="{sw}" stroke-linejoin="round" stroke-linecap="round" {ex}/>'
def p_(d,f): return f'<path d="{d}" fill="{f}"/>'
def L(d,c,w): return f'<path d="{d}" fill="none" stroke="{c}" stroke-width="{w}" stroke-linecap="round" stroke-linejoin="round"/>'
def E(x,y,a,b,f,sw=0): return f'<ellipse cx="{x}" cy="{y}" rx="{a}" ry="{b}" fill="{f}"'+(f' stroke="{O}" stroke-width="{sw}"' if sw else '')+'/>'
def eyes(x,y,g=30,s=1): return E(x-g,y,8.5*s,11.5*s,O)+E(x+g,y,8.5*s,11.5*s,O)
_n=[0]
def clip(shape,body):
    _n[0]+=1; return f'<clipPath id="c{_n[0]}">{shape}</clipPath><g clip-path="url(#c{_n[0]})">{body}</g>'
def box(x,y,w,h,r,f,inner,sw=8):
    "안쪽 그림을 둥근 네모로 자르고 테두리를 두른다"
    s=f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{r}"/>'
    return clip(s,r_(x,y,w,h,0,f)+inner)+R(x,y,w,h,r,'none',sw)
def flame(x,y,s): return f'<g transform="translate({x},{y}) scale({s})">'+p_('M0,0 C-16,0 -18,-18 -9,-28 C-9,-20 -4,-20 -3,-26 C-3,-38 4,-42 8,-48 C7,-34 18,-28 16,-12 C15,-4 9,0 0,0Z','#ff7a2f')+p_('M1,0 C-7,0 -8,-10 -2,-16 C0,-12 4,-18 5,-24 C11,-14 11,0 1,0Z','#ffd23f')+'</g>'
def salmon(x,y,w=62,h=30):
    return R(x,y+h*.45,w,h*.95,10,'#ffffff',6)+P(f'M{x-3},{y+h*.62} Q{x-4},{y} {x+w*.3},{y} L{x+w*.75},{y} Q{x+w+4},{y} {x+w+3},{y+h*.62} Z','#ff8a54',6)+L(f'M{x+w*.28},{y+6} l-6,{h*.38} M{x+w*.55},{y+6} l-6,{h*.38} M{x+w*.8},{y+7} l-5,{h*.32}','#ffc3a0',5)
def choco():
    # 4구 두 줄 = 4칸 족보 두 장
    g=r_(0,0,200,200,0,'#8a4b32')+r_(0,150,200,50,0,'#6d3724')
    g+=r_(14,20,172,96,12,'#4c2418')
    kinds=['#6b3320','#fbe6c8','#d8465a','#6b3320','#fbe6c8','#d8465a','#6b3320','#fbe6c8']; line=['#c98a62','#8a4b32','#ffb9b9','#c98a62','#8a4b32','#ffb9b9','#c98a62','#8a4b32']
    for i in range(8):
        x=22+(i%4)*40; y=27+(i//4)*43; g+=R(x,y,35,36,9,kinds[i],5)
        g+=L([f'M{x+9},{y+22} L{x+22},{y+11} M{x+15},{y+27} L{x+27},{y+16}',f'M{x+10},{y+18} q4,-8 8,0 t8,0'][i%2],line[i],4)
    g+=r_(0,124,200,34,0,C)+r_(0,152,200,8,0,CS)+eyes(100,140,34,.85)
    return box(4,10,192,186,26,'#8a4b32',g)
def brick():
    g=r_(0,0,200,200,0,'#d9764a')
    for j,y in enumerate(range(8,200,26)):
        g+=L(f'M0,{y} H200','#b9552f',5)
        for x in range(-20 if j%2 else 5,210,50): g+=L(f'M{x},{y} v26','#b9552f',5)
    g+=r_(0,4,200,66,0,C)+r_(0,62,200,12,0,CS)+L('M0,76 H200',O,8)
    g+=P('M54,196 V138 Q54,98 100,98 Q146,98 146,138 V196Z','#3a1f2a',8)+flame(84,190,1.15)+flame(118,190,.95)
    g+=E(28,118,13,24,'#f7d59a',6)+E(172,124,13,24,'#f7d59a',6)+L('M25,112 v5 M31,124 v5 M169,118 v5 M175,130 v5','#c98a4b',4)+eyes(100,40,34)
    return box(4,8,192,188,30,'#d9764a',g)+P('M84,8 V-4 H116 V8','#b9552f',8)
def espresso():
    g=r_(0,0,200,200,0,C)+r_(0,4,200,30,0,'#8d5a3b')+r_(0,28,200,7,0,'#6f4229')
    g+=E(30,20,5,5,'#ffd23f')+E(48,20,5,5,'#fbf0dc')+eyes(100,60,36)
    g+=r_(22,86,156,82,14,O)+R(62,80,76,22,8,'#8d5a3b',6)+R(76,100,12,14,3,'#cfd6e4',5)+R(112,100,12,14,3,'#cfd6e4',5)
    g+=L('M82,116 V132','#c98a4b',7)+L('M118,116 V132','#5b8def',7)
    g+=P('M72,130 H128 V146 Q128,162 112,162 H88 Q72,162 72,146Z','#ffffff',6)+L('M128,138 q14,0 10,12 q-4,6 -12,4',O,6)
    g+=r_(0,168,200,30,0,CS)+r_(0,176,200,24,0,'#8d5a3b')
    return box(4,6,192,190,28,C,g)
def kids():
    # 네 꼭짓점의 깃발 = 어린이 정식의 깃발, 네모 식판
    g=r_(0,0,200,200,0,'#4fb0e8')+r_(0,172,200,30,0,'#2f86c4')
    g+=R(16,18,168,98,20,'#eaf7ff',6)+R(16,124,80,46,14,'#eaf7ff',6)+R(104,124,80,46,14,'#eaf7ff',6)
    g+=P('M34,106 Q34,44 100,44 Q166,44 166,106 Z','#ffc93c',7)+p_('M38,102 Q46,96 162,102 L162,102 Z','#e8a71c')+p_('M62,62 Q82,48 104,58 Q124,48 138,64 Q128,76 114,68 Q100,80 88,68 Q72,78 62,62Z','#ef4458')+eyes(100,88,28)
    g+=E(38,146,12,12,'#ef4458',5)+E(62,150,12,12,'#ef4458',5)+E(80,143,9,9,'#58bd5b',4)
    g+=P('M118,158 Q114,136 132,140 Q140,132 150,140 Q172,136 170,158Z','#c98146',5)
    s=box(4,4,192,192,30,'#4fb0e8',g)
    return s+L('M112,46 V-14',O,12)+L('M112,46 V-14','#e9c48a',5)+P('M114,-16 L156,-4 L114,12Z','#ef4458',7)
def dalgona():
    g=r_(0,0,200,200,0,'#aeb9cf')+r_(0,168,200,40,0,'#8390ac')+L('M22,40 V150','#dfe6f3',7)
    g+=R(24,24,152,146,20,'#eda54a',7)+r_(30,148,140,18,10,'#c97f28')
    g+=L('M44,92 Q44,44 100,42 Q156,44 156,92 Q146,80 137,92 Q128,80 119,92 Q109,80 100,92 Q91,80 81,92 Q72,80 63,92 Q54,80 44,92Z','#a85f16',8)
    g+=L('M100,92 V138 Q100,152 88,150 Q80,148 80,140','#a85f16',8)+eyes(100,68,24,.95)
    s=box(4,8,192,188,30,'#aeb9cf',g)
    return s+L('M134,120 L176,58',O,14)+L('M134,120 L176,58','#e6ebf5',6)+R(166,34,24,32,8,'#ef4458',7,'transform="rotate(34 178 50)"')
def dolsot():
    top=P('M16,64 Q16,30 44,26 H156 Q184,30 184,64 Z','#ffffff',8)
    cols=['#ffcf4a','#58bd5b','#fbe6c8','#a5673f','#ef6a4a','#f59b3a']
    st=''.join(f'<rect x="{16+i*28.5}" y="20" width="29" height="60" fill="{c}"/>'+L(f'M{26+i*28.5},34 v22 M{35+i*28.5},32 v24','#00000022',4) for i,c in enumerate(cols))
    top=clip('<path d="M16,66 Q16,30 44,26 H156 Q184,30 184,66 Z"/>',st)+P('M16,66 Q16,30 44,26 H156 Q184,30 184,66 Z','none',8)
    top+=E(100,36,32,20,'#ffffff',7)+E(100,32,14,11,'#ffbc18')
    g=r_(0,0,200,200,0,'#77738f')+r_(0,56,200,20,0,'#9a96b3')+r_(0,150,200,50,0,'#5b5773')+L('M24,92 V136','#a5a1bd',7)+eyes(100,112,36)
    b=box(4,58,192,122,28,'#77738f',g)
    return L('M150,40 L176,2',O,15)+L('M150,40 L176,2','#cfd6e4',7)+E(180,-4,11,14,'#cfd6e4',7)+top+b+R(14,178,172,18,8,'#b9773c',7)
def belt():
    # 오른쪽으로 나간 접시가 왼쪽에서 들어온다
    g=r_(0,0,200,200,0,C)+r_(0,4,200,40,0,'#e8485a')
    for x in range(0,200,50): g+=r_(x,4,25,40,0,'#ffffff')
    g+=L('M0,46 H200',O,8)+eyes(100,68,32)+r_(0,88,200,76,0,'#3a3550')+r_(0,88,200,10,0,O)
    g+=r_(0,140,200,18,0,'#8390ac')+L('M10,149 H200','#5b6684',5)
    for x in(18,58,98,138,178): g+=L(f'M{x-5},143 l8,6 l-8,6','#dfe6f3',5)
    g+=r_(0,162,200,40,0,CS)+r_(0,176,200,30,0,'#e8485a')
    dish=lambda x,c:E(x,138,34,8,c,6)+salmon(x-25,102,50,24)
    return box(4,8,192,188,26,C,g+dish(100,'#ffc93c')+dish(8,'#5b8def')+dish(192,'#5b8def'))
def nine():
    g=r_(0,0,200,200,0,'#7a3b2a')+r_(0,180,200,20,0,'#5a281c')
    cols=['#ffcf4a','#ef6a4a','#fbe6c8','#58bd5b',None,'#a5673f','#f59b3a','#ffffff','#7ac77d']
    for i,c in enumerate(cols):
        x=20+(i%3)*55; y=16+(i//3)*55
        if c: g+=R(x,y,50,50,10,c,6)+L(f'M{x+14},{y+14} v22 M{x+25},{y+12} v26 M{x+36},{y+14} v22','#00000026',5)
    s=box(4,4,192,192,26,'#7a3b2a',g)
    return s+L('M20,176 V188 M180,176 V188','#d9a441',6)+R(66,62,68,68,18,C,8)+r_(71,115,58,10,6,CS)+eyes(100,94,16,.95)
def pasta():
    g=r_(0,0,200,200,0,C)+r_(0,4,200,36,0,'#2fa08e')+r_(0,34,200,8,0,'#1f7567')+eyes(100,66,36)
    g+=R(28,90,144,26,12,'#2fa08e',7)+r_(0,176,200,30,0,CS)
    for i,x in enumerate(range(42,164,15)): g+=L(f'M{x},112 q{-7 if i%2 else 7},16 0,30 t0,{26+i%3*5}',O,13)
    for i,x in enumerate(range(42,164,15)): g+=L(f'M{x},112 q{-7 if i%2 else 7},16 0,30 t0,{26+i%3*5}','#ffdf8a',7)
    g+=R(28,90,144,26,12,'#2fa08e',7)
    s=box(4,8,192,188,28,C,g)
    return P('M44,10 L36,-10 H164 L156,10Z','#2fa08e',8)+s+L('M192,66 H206 V46',O,16)+L('M192,66 H206 V46','#cfd6e4',7)+E(206,42,9,9,'#ef4458',6)
def waffle():
    g=r_(0,0,200,200,0,'#e9a94d')
    for i in range(4):
        for j in range(2):
            x=20+i*42; y=112+j*38; g+=R(x,y,34,30,7,'#c77f2b',5)+r_(x+4,y+3,26,7,3,'#a8651c')
    g+=r_(0,4,200,90,0,C)+r_(0,82,200,12,0,CS)+eyes(100,48,36)+L('M0,98 H200',O,9)
    s=box(4,4,192,192,30,'#e9a94d',g)
    return s+R(-12,84,24,30,9,'#8f7ae0',7)+R(188,84,24,30,9,'#8f7ae0',7)+R(82,-10,36,18,8,'#8f7ae0',7)
def hotpot():
    g=r_(0,0,100,200,0,'#e23f3f')+r_(100,0,100,200,0,C)+r_(0,164,100,40,0,'#b32b2b')+r_(100,164,100,40,0,CS)
    g+=eyes(100,128,46)
    b=box(4,72,192,124,28,C,g+L('M100,70 C80,104 120,140 100,200',O,0.1))
    soup=r_(0,20,100,70,0,'#ff6a4a')+r_(100,20,100,70,0,'#fff3dc')+E(36,54,11,8,'#ffb03a')+E(66,46,9,7,'#ffb03a')+E(52,66,8,6,'#8c1d1d')+E(136,50,13,10,'#58bd5b')+E(166,60,12,9,'#e8cfa0')+L('M100,20 V90',O,9)
    s=clip('<path d="M14,80 V48 Q14,30 34,30 H166 Q186,30 186,48 V80Z"/>',soup)+P('M14,80 V48 Q14,30 34,30 H166 Q186,30 186,48 V80Z','none',8)
    return R(-12,92,24,34,10,'#8390ac',7)+R(188,92,24,34,10,'#8390ac',7)+s+b
def lunch():
    # 난로 위에서 데운 양은 도시락: 뚜껑이 반쯤 열리고 달걀프라이
    g=r_(0,0,200,200,0,'#e6b93f')+r_(0,160,200,40,0,'#b98a22')+L('M24,96 V146','#ffe08a',8)+eyes(100,122,36)+R(80,146,40,12,5,'#b98a22',5)
    b=box(4,78,192,118,24,'#e6b93f',g)
    rice=R(14,28,172,70,18,'#ffffff',8)+E(68,54,34,20,'#ffffff',6)+E(68,52,14,11,'#ffbc18')+P('M116,40 q14,-10 24,2 q12,-6 20,6 q8,14 -10,18 h-26 q-18,-8 -8,-26Z','#e0573f',6)+E(166,66,8,8,'#58bd5b',5)
    lid=f'<g transform="rotate(-7 100 20)">'+R(2,-6,196,34,14,'#f2cb55',8)+L('M22,8 H120','#fff0b0',6)+'</g>'
    return rice+lid+b
def burger():
    bun=P('M8,72 Q8,6 100,6 Q192,6 192,72Z','#f0ad55',8)+eyes(100,48,36)+''.join(L(f'M{x},{y} l7,-4','#fff0c8',7) for x,y in((58,26),(96,19),(134,26)))
    lay=lambda y:R(8,y+18,184,22,10,'#8d4b2e',7)+P(f'M6,{y+4} H194 V{y+12} q-12,16 -24,2 q-12,14 -23,0 q-12,14 -24,0 q-12,14 -23,0 q-12,14 -23,0 q-12,14 -24,0 q-12,14 -23,0 q-12,14 -24,-2 q-4,2 -6,0Z','#7ac74f',6)
    return bun+lay(68)+lay(108)+R(6,152,188,44,20,'#f0ad55',8)+r_(12,178,176,13,8,'#cf8a36')
def bigben():
    g=r_(0,0,200,200,0,C)+r_(0,4,200,30,0,'#2f7d62')+r_(0,28,200,8,0,'#1f5a46')+r_(0,170,200,7,0,'#3a5fc0')+r_(0,178,200,30,0,CS)
    g+=E(100,84,44,44,'#d9ab4b',7)+E(100,84,31,31,'#ffffff',6)+L('M100,61 v5 M100,102 v5 M77,84 h5 M118,84 h5',O,5)+L('M100,84 V70 M100,84 L111,78',O,6)+eyes(100,146,40)
    s=box(4,12,192,184,30,C,g)
    return P('M70,12 L100,-22 L130,12Z','#2f7d62',8)+P('M8,92 L-16,70 L-22,84 L6,134Z',C,8)+L('M194,78 q26,0 22,34 q-4,26 -24,24',O,20)+L('M194,78 q26,0 22,34 q-4,26 -24,24',C,7)+s
def cola():
    g=r_(0,0,200,200,0,'#6b2a24')+r_(0,40,200,66,0,C)+r_(0,98,200,8,0,CS)+eyes(100,70,34)+L('M36,54 V160','#b8655a',7)
    for x,y,a in((70,130,8),(104,150,11),(140,126,7),(132,164,7),(78,166,6),(156,150,5)): g+=E(x,y,a,a,'#f0d6c2')
    g+=r_(0,184,200,30,0,'#4a1a17')
    s=box(12,20,176,176,24,'#6b2a24',g)
    foam=''.join(E(x,y,a,a*.9,'#fff6e6',7) for x,y,a in((50,16,22),(150,16,22),(100,4,30)))+r_(40,14,120,20,10,'#fff6e6')
    return R(20,8,160,24,11,'#cfd6e4',8)+foam+s
ART=dict(artisan=choco(),wall=brick(),alchemist=espresso(),marathon=kids(),gambler=dalgona(),joker=dolsot(),navigator=belt(),explorer=nine(),sewer=pasta(),mirror=waffle(),colorblind=hotpot(),retro=lunch(),architect=burger(),runner=bigben(),fever=cola())
if __name__=='__main__':
    J=[dict(svg=f'<svg xmlns="http://www.w3.org/2000/svg" width="320" height="320" viewBox="-60 -60 320 320">{b}</svg>',out=f'ch_{n}.png',w=320,h=320,scale=2) for n,b in ART.items()]
    json.dump(J,open('chars.json','w')); subprocess.run(['node','render.js','chars.json'],check=True)
    from PIL import Image,ImageDraw
    o=Image.new('RGBA',(5*330,3*330),'#1c1d2d'); d=ImageDraw.Draw(o)
    for i,n in enumerate(ART):
        x=i%5*330;y=i//5*330; d.rounded_rectangle((x+60,y+60,x+260,y+260),20,fill='#34374f'); o.alpha_composite(Image.open(f'ch_{n}.png').convert('RGBA').resize((320,320),Image.LANCZOS),(x,y))
    o.save('chars.png')
