# 평소 · 매치 · 능력 움직임: 프레임마다 SVG를 만든다 (칸 = 0~200, 바닥 가운데 = 100,200). 시트로 묶는 건 make_sheets.py
import json,subprocess,math,sys
from chars import *
from candidates import ST,SD,W,WD,cup
sin,cos,pi=math.sin,math.cos,math.pi
clamp=lambda v,a=0,b=1:max(a,min(b,v))
def ss(t): t=clamp(t); return t*t*(3-2*t)
def kf(u,keys):
    "키프레임 사이를 부드럽게"
    for (a,x),(b,y) in zip(keys,keys[1:]):
        if u<=b: return x+(y-x)*ss((u-a)/max(b-a,1e-6))
    return keys[-1][1]
def G(b,x=0,y=0,s=1,r=0,ox=0,oy=0,op=1,ex=''):
    return f'<g transform="translate({x+ox:.2f},{y+oy:.2f}) rotate({r:.2f}) scale({s if isinstance(s,str) else f"{s:.3f}"}) translate({-ox},{-oy})" opacity="{clamp(op):.2f}" {ex}>{b}</g>'
def squash(b,q,lean=0,dy=0):
    "바닥(100,200) 기준으로 눌림. q>0이면 납작"
    return f'<g transform="translate(100,{200+dy:.2f}) rotate({lean:.2f}) scale({1+q*.7:.4f},{1-q:.4f}) translate(-100,-200)">{b}</g>'
def eye2(x,y,g=30,s=1,shut=0):
    return L(f'M{x-g-8*s},{y} h{16*s} M{x+g-8*s},{y} h{16*s}',O,5*s) if shut else eyes(x,y,g,s)
def spark(x,y,s,op=1,c='#fff1b8'): return G(f'<path d="M0,-26 Q3,-3 26,0 Q3,3 0,26 Q-3,3 -26,0 Q-3,-3 0,-26Z" fill="{c}" stroke="{O}" stroke-width="7" paint-order="stroke"/>',x,y,s,op=op)
def puff(x,y,s,op): return G(f'<g fill="#ffffff"><circle cx="-14" cy="4" r="15"/><circle cx="14" cy="5" r="14"/><circle cx="0" cy="-10" r="17"/></g>',x,y,s,op=op)
# ---- 회전초밥 ----
def tamago(x,y): return R(x,y+10,50,24,8,'#ffffff',6)+R(x-2,y,54,17,7,'#ffd257',6)+r_(x+19,y,12,33,0,'#2d5a44')+L(f'M{x+19},{y} v33 M{x+31},{y} v33',O,3)
def plate(x,k,y=0):
    c='#ffc93c' if k%2==0 else '#5b8def'
    return G(E(x,138,34,8,c,6)+(salmon(x-25,102,50,24) if k%2==0 else tamago(x-25,101)),0,y)
def belt(shift=0,hop=0,shut=0,out=None):
    g=r_(0,30,200,170,0,C)+eye2(100,70,32,1,shut)+r_(0,90,200,76,0,'#3a3550')+r_(0,88,200,9,0,O)
    g+=r_(0,140,200,18,0,SD)+L('M0,149 H200','#5b6684',5)
    for i in range(-1,5): x=(shift%50)+i*50; g+=L(f'M{x-5},143 l8,6 l-8,6','#dfe6f3',5)
    g+=r_(0,162,200,40,0,CS)+r_(0,176,200,30,0,'#e8485a')+r_(0,190,200,10,0,'#b8303f')
    n=math.floor(shift/100); 
    for i in range(-1,3): g+=plate(shift-n*100+i*100,i-n)
    s=box(4,34,192,162,26,C,g)
    a=''.join(r_(x,0,25,50,0,'#e8485a' if i%2==0 else '#ffffff') for i,x in enumerate(range(0,200,25)))+r_(0,38,200,14,0,'#00000018')
    aw=clip('<path d="M4,50 V28 Q4,6 28,6 H172 Q196,6 196,28 V50Z"/>',a)+P('M4,50 V28 Q4,6 28,6 H172 Q196,6 196,28 V50Z','none',8)
    s+=G(aw,0,-hop)
    if out is not None and 0<out<1:
        o=1-(1-out)**2; f=1-clamp((out-.55)/.45)
        s+=G(plate(0,0),196+o*110,-o*10,1,op=f)+G(plate(0,0),-110+o*106,-10+o*10,1,op=clamp(out/.35)*(1-clamp((out-.8)/.2)))
    return s
def navigator(m,i,n):
    if m=='idle': u=i/n; return squash(belt(u*200,shut=i in(20,21)),.012*sin(u*4*pi))
    u=i/(n-1)
    if m=='match': return squash(belt(ss(u)*200,kf(u,[(0,0),(.25,16),(.55,-3),(.75,3),(1,0)])),kf(u,[(0,0),(.12,-.05),(.4,.10),(.65,-.03),(1,0)]))
    return squash(belt(ss(u)*600,kf(u,[(0,0),(.1,10),(.25,0),(.4,8),(.55,0),(1,0)]),out=(u-.12)/.62),kf(u,[(0,0),(.1,.09),(.25,-.05),(.45,.04),(.7,-.02),(1,0)]))+(spark(212,96,.5*sin(clamp((u-.2)/.4)*pi),1)+spark(-14,96,.5*sin(clamp((u-.45)/.4)*pi),1) if .2<u<.85 else '')
# ---- 초콜릿 상자 ----
KIND=['#6b3320','#fbe6c8','#d8465a','#6b3320','#fbe6c8','#d8465a','#6b3320','#fbe6c8']; LINE=['#c98a62','#8a4b32','#ffb9b9','#c98a62','#8a4b32','#ffb9b9','#c98a62','#8a4b32']
def bonbon(i,dy=0,s=1):
    x=22+(i%4)*40; y=27+(i//4)*43
    g=R(0,0,35,36,9,KIND[i],5)+L(['M9,22 L22,11 M15,27 L27,16','M10,18 q4,-8 8,0 t8,0'][i%2],LINE[i],4)
    return G(g,x,y+dy,s,ox=17,oy=18)
def cocoa(pop=(0,)*8,shut=0,shine=-1):
    g=r_(0,0,200,200,0,'#8a4b32')+r_(0,150,200,50,0,'#6d3724')+r_(14,20,172,96,12,'#4c2418')
    for i in range(8): g+=R(22+(i%4)*40,27+(i//4)*43,35,36,9,'#3a1a10',0)
    g+=r_(0,124,200,34,0,C)+r_(0,152,200,8,0,CS)+eye2(100,140,34,.85,shut)
    s=box(4,10,192,186,26,'#8a4b32',g)
    for i in sorted(range(8),key=lambda k:(k//4,pop[k])): s+=bonbon(i,-pop[i],1+pop[i]*.004)
    if shine>=0: s+=clip('<rect x="14" y="20" width="172" height="96" rx="12"/>',f'<path d="M{shine*300-60},10 l26,0 l-50,120 l-26,0Z" fill="#ffffff" opacity=".28"/>')
    return s
def artisan(m,i,n):
    if m=='idle': u=i/(n-1); return squash(cocoa(shut=i==n-1),.022*ss(u))
    u=i/(n-1)
    if m=='match': return squash(cocoa([max(0,14*sin(clamp((u-.18-.03*(k%4))/.5)*pi)) for k in range(8)]),kf(u,[(0,0),(.18,.10),(.42,-.04),(.7,.02),(1,0)]))
    pop=[34*sin(clamp((u-.06-.06*(k%4)-(.3 if k<4 else 0))/.3)*pi) for k in range(8)]
    e=''.join(spark(40+(k%4)*40,(64 if k>3 else 22)-pop[k],.42*sin(clamp((u-.12-.06*(k%4)-(.3 if k<4 else 0))/.3)*pi)) for k in range(8) if 0<(u-.12-.06*(k%4)-(.3 if k<4 else 0))/.3<1)
    return squash(cocoa(pop),kf(u,[(0,0),(.08,.07),(.2,-.02),(.38,.05),(.5,-.02),(.8,.01),(1,0)]))+e
# ---- 벽돌 화덕 ----
def flames(t,k=1): return ''.join(G(flame(0,0,s*k*(1+.10*sin(t*2*pi+p))),x,192,1,r=5*sin(t*2*pi+p*1.7)) for x,s,p in((80,1.05,0),(121,.92,2.2),(101,1.2,4)))
def oven(t=0,hop=0,k=1,shut=0,tilt=0):
    g=r_(0,40,200,160,0,'#d9764a')
    for j,y in enumerate(range(60,200,26)):
        g+=L(f'M0,{y} H200','#b9552f',5)
        for x in range(-20 if j%2 else 5,210,50): g+=L(f'M{x},{y} v26','#b9552f',5)
    mouth='M54,204 V138 Q54,98 100,98 Q146,98 146,138 V204Z'
    g+=P(mouth,'#3a1f2a',8)+clip(f'<path d="{mouth}"/>',flames(t,min(k,1.5)))+P(mouth,'none',8)
    g+=E(28,122,13,24,'#f7d59a',6)+E(172,128,13,24,'#f7d59a',6)+L('M25,116 v5 M31,128 v5 M169,122 v5 M175,134 v5','#c98a4b',4)
    s=box(4,50,192,146,22,'#d9764a',g)
    h=r_(0,0,200,90,0,C)+r_(0,60,200,30,0,CS)+eye2(100,42,34,1,shut)
    hood=P('M84,14 V-2 H116 V14','#b9552f',8)+clip('<path d="M4,78 V36 Q4,8 32,8 H168 Q196,8 196,36 V78Z"/>',h)+P('M4,78 V36 Q4,8 32,8 H168 Q196,8 196,36 V78Z','none',8)
    return s+G(hood,0,-hop,r=tilt,ox=100,oy=78)
def wall(m,i,n):
    if m=='idle': u=i/(n-1); return squash(oven(u*2,shut=i==n-1),.018*ss(u))
    u=i/(n-1)
    if m=='match': return squash(oven(u*3,kf(u,[(0,0),(.25,26),(.5,-2),(.7,5),(1,0)]),kf(u,[(0,1),(.3,1.35),(1,1)]),tilt=kf(u,[(0,0),(.25,-6),(.55,1),(1,0)])),kf(u,[(0,0),(.12,-.05),(.45,.09),(.7,-.03),(1,0)]))
    k=kf(u,[(0,1),(.15,1.5),(.6,1.5),(1,1)])
    s=oven(u*5,kf(u,[(0,0),(.12,20),(.5,16),(.68,-3),(1,0)]),k,tilt=3*sin(u*40)*kf(u,[(0,0),(.15,1),(.5,1),(.65,0),(1,0)]))
    f=''
    for j in range(9):
        a=clamp((u-.06-j*.05)/.42)
        if 0<a<1: sd=(-1)**j; f+=G(flame(0,0,1.25-.5*a),100+sd*(14+(j%3)*26)*(.4+a),60-200*a*(1-.3*a),1,r=sd*(10+20*a),op=1-clamp((a-.6)/.4))
    return squash(f+s,kf(u,[(0,0),(.08,.08),(.2,-.05),(.5,-.03),(.7,.05),(1,0)]))
# ---- 파스타 기계 ----
def noodles(t,ln,y0=112):
    o=''
    for w,c in((13,O),(7,'#ffdf8a')):
        for i,x in enumerate(range(42,164,15)):
            k=ln+(i%3)*6; d=7*sin(t*2*pi+i*1.3); o+=L(f'M{x},{y0} c{d:.1f},{k*.33:.1f} {-d:.1f},{k*.66:.1f} {d*.6:.1f},{k:.1f}',c,w)
    return o
def press(t=0,a=.8,ln=56,hop=0,shut=0,long=False,tilt=0):
    g=r_(0,0,200,200,0,C)+r_(0,4,200,36,0,'#2fa08e')+r_(0,34,200,8,0,'#1f7567')+eye2(100,66,36,1,shut)+r_(0,176,200,30,0,CS)
    if not long: g+=noodles(t,ln)
    cy=66+20*sin(a); cr=L(f'M192,66 H207 V{cy:.1f}',O,16)+L(f'M192,66 H207 V{cy:.1f}','#cfd6e4',7)+E(207,cy,9,9,'#ef4458',6)
    hp=G(P('M44,12 L34,-10 H166 L156,12Z','#2fa08e',8)+L('M44,-3 H120','#7fd6c6',5),0,-hop,r=tilt,ox=100,oy=10)
    s=cr+hp+box(4,8,192,188,28,C,g)+(noodles(t,ln) if long else '')+R(28,90,144,26,12,'#2fa08e',7)+L('M42,99 H92','#7fd6c6',5)
    return s
def bowl(): return P('M-44,-4 Q-44,-34 0,-36 Q44,-34 44,-4Z','#ffdf8a',7)+L('M-28,-14 q10,-16 22,-4 t22,-2 q8,-6 14,4','#e8a83c',5)+E(6,-34,15,8,'#ef4458',6)+P('M-52,-6 H52 Q48,34 14,36 H-14 Q-48,34 -52,-6Z',C,7)+p_('M-42,16 Q-34,32 -14,32.500 H14 Q34,32 42,16Z',CS)
def sewer(m,i,n):
    if m=='idle': u=i/(n-1); return squash(press(u*.5,.8+.5*sin(u*pi),shut=i==n-1),.018*ss(u))
    u=i/(n-1)
    if m=='match': return squash(press(.5*u,.8+u*2*pi,56+16*sin(u*pi),kf(u,[(0,0),(.25,22),(.5,-1),(.7,4),(1,0)]),tilt=kf(u,[(0,0),(.25,-7),(.55,1),(1,0)])),kf(u,[(0,0),(.12,-.05),(.42,.09),(.68,-.03),(1,0)]))
    ln=kf(u,[(0,56),(.12,50),(.45,112),(.65,104),(.85,56),(1,56)])
    b=''
    if u>.3:
        a=clamp((u-.3)/.25); q=1-(1-a)**3; b=G(bowl(),100,30-78*q,.25+.75*q+.12*sin(a*pi),r=6*sin(u*18),op=1-clamp((u-.82)/.18))+''.join(spark(100+x,-46+y,.45*sin(clamp((u-.4-d)/.35)*pi)) for x,y,d in((-72,8,0),(70,-14,.08),(-44,-42,.16)) if 0<(u-.4-d)/.35<1)
    return b+squash(press(u*4,.8+ss(u)*6*pi,ln,kf(u,[(0,0),(.28,0),(.36,9),(.5,0),(1,0)]),long=ln>70),kf(u,[(0,0),(.1,.07),(.3,-.03),(.38,.06),(.55,-.02),(1,0)]))
# ---- 추억의 도시락 ----
def tin(rot=-7,dy=0,shut=0,gray=0,hop=0,steam=None):
    g=r_(0,70,200,140,0,'#e6b93f')+r_(0,160,200,40,0,'#b98a22')+L('M24,100 V146','#ffe08a',8)+eye2(100,124,36,1,shut)+R(80,148,40,12,5,'#b98a22',5)
    b=box(4,78,192,118,24,'#e6b93f',g)
    rice=R(14,28,172,70,18,'#ffffff',8)+E(68,56,34,20,'#ffffff',6)+E(68,54,14,11,'#ffbc18')+P('M116,42 q14,-10 24,2 q12,-6 20,6 q8,14 -10,18 h-26 q-18,-8 -8,-26Z','#e0573f',6)+E(166,68,8,8,'#58bd5b',5)
    lid=G(R(2,-6,196,34,14,'#f2cb55',8)+r_(8,16,184,8,4,'#d9a83a')+L('M22,5 H120','#fff0b0',6),0,-dy,r=rot,ox=10,oy=26)
    st=''
    if steam is not None:
        for j in range(3):
            a=(steam+j/3)%1; st+=puff(60+j*40+6*sin(a*6),20-44*a,.45+.35*a,.85*sin(a*pi))
    return f'<g style="filter:grayscale({gray:.2f})">'+rice+st+lid+b+'</g>'
def retro(m,i,n):
    if m=='idle': u=i/(n-1); return squash(tin(-7+1.6*sin(u*2*pi),shut=i==n-1),.02*ss(u))
    u=i/(n-1)
    if m=='match': return squash(tin(kf(u,[(0,-7),(.28,-26),(.5,-3),(.7,-9),(1,-7)]),kf(u,[(0,0),(.28,16),(.5,-4),(1,0)])),kf(u,[(0,0),(.12,-.05),(.45,.09),(.7,-.03),(1,0)]))
    gr=kf(u,[(0,0),(.12,1),(.72,1),(.92,0),(1,0)])
    s=tin(kf(u,[(0,-7),(.1,0),(.32,-24),(.62,-20),(.76,-3),(1,-7)]),kf(u,[(0,0),(.1,-4),(.32,58),(.6,52),(.76,-4),(1,0)]),gray=gr,steam=u*1.4 if .2<u<.75 else None)
    e=''.join(spark(100+x,20+y,.5*sin(clamp((u-.2-d)/.4)*pi),c='#ffffff') for x,y,d in((-104,-18,0),(98,-38,.1),(-40,-76,.2)) if 0<(u-.2-d)/.4<1)
    return squash(s,kf(u,[(0,0),(.1,.09),(.28,-.05),(.6,-.02),(.76,.06),(1,0)]))+e
# ---- 에스프레소 머신 ----
def esp(needle=0,flow=.5,fill=.4,hop=0,cups=0,shut=0,steam=None,shake=0):
    s=G(cup(58,0,.95,True)+cup(108,0,.95,True),0,-cups-hop)
    s+=R(20,84,160,86,6,'#3a3550',8)+r_(27,150,146,14,0,'#2b2740')
    s+=L('M168,92 V122 Q168,132 158,139',O,15)+L('M168,92 V122 Q168,132 158,139',ST,6)
    f=2.5+5*flow; s+=L('M88,124 V148 M106,124 V148','#c98a4b',f)
    s+=cup(97,152,1.0)+(E(97,137.5,17,3.4,W) if fill>.3 else '')+L('M77,136 H117',O,3)
    s+=R(78,92,38,16,4,ST,6)+L('M66,113 H14',O,25)+L('M66,113 H16',W,13)+L('M24,110 H54','#d39a6c',4)+R(66,104,62,18,7,SD,6)+L('M76,110 H112',ST,4)+P('M83,122 h9 v6 h-9Z M101,122 h9 v6 h-9Z',SD,5)
    h=r_(0,14,200,16,0,ST)+r_(0,82,200,14,0,CS)+eye2(76,58,30,1,shut)
    an=-130+needle*150; x=158+15*cos(an*pi/180); y=58+15*sin(an*pi/180)
    h+=E(158,58,20,20,'#ffffff',7)+L(f'M158,58 L{x:.1f},{y:.1f}','#ef4458',5)
    s+=G(box(4,14,192,80,22,C,h),shake,-hop)
    s+=box(4,164,192,32,12,ST,r_(0,184,200,14,0,SD)+''.join(L(f'M{x},173 h12',O,5) for x in range(26,170,24)))
    if steam is not None:
        for j in range(4):
            a=(steam+j/4)%1; s+=puff(152+30*a+8*sin(j*2),140-60*a,.3+.75*a,.95*sin(a*pi))
    return s
def bean(c): return E(0,0,15,18,c,6)+L('M2,-11 q-9,10 0,22',O,4)
def alchemist(m,i,n):
    if m=='idle': u=i/(n-1); return squash(esp(.35+.12*sin(u*2*pi),.25+.2*sin(u*pi),shut=i==n-1),.016*ss(u))
    u=i/(n-1)
    if m=='match': return squash(esp(.35+.5*sin(u*pi),.25+.7*sin(u*pi),hop=kf(u,[(0,0),(.25,14),(.5,-2),(.7,3),(1,0)]),cups=kf(u,[(0,0),(.32,20),(.6,0),(1,0)])),kf(u,[(0,0),(.12,-.05),(.45,.09),(.7,-.03),(1,0)]))
    w=kf(u,[(0,0),(.12,1),(.6,1),(.8,0),(1,0)])
    s=esp(.35+.62*w,.25+.75*w,cups=max(0,8*w*abs(sin(u*24))),shake=2.6*w*sin(u*60),steam=u*3 if .1<u<.85 else None)
    e=''
    for j,c in enumerate(('#ec4d5c','#4487f5','#f8b92f','#58bd5b','#8d5a3b')):
        a=clamp((u-.14-j*.05)/.55)
        if 0<a<1: ang=(-150+j*30)*pi/180; e+=G(bean(c),100+cos(ang)*150*a,6+sin(ang)*190*a+110*a*a,.95,r=(j-2)*140*a,op=1-clamp((a-.7)/.3))
    return e+squash(s,kf(u,[(0,0),(.1,.07),(.25,-.03),(.6,-.02),(.78,.04),(1,0)]))
# ---- 음료 자판기 ----
CAN=['#ffc93c','#ef4458','#4487f5','#58bd5b','#ffc93c','#ef4458','#4487f5','#58bd5b','#ffc93c']
def can(c): return R(-13,-19,26,38,7,c,6)+r_(-10,-16,20,5,2,'#e9eef8')+r_(-10,11,20,5,2,'#e9eef8')+r_(-7,-7,6,14,3,'#ffffff88')
def vend(lit=(1,)*9,press=-1,flap=0,out=0,shut=0,hop=0,shake=0):
    g=r_(0,0,200,200,0,'#ef4f5f')+r_(0,184,200,24,0,'#b8303f')
    g+=R(16,60,116,86,10,'#dff4ff',6)
    for i in range(9):
        x=28+(i%3)*33; y=63+(i//3)*28; g+=r_(x-3,y+22,32,4,2,'#a9c4d8')+R(x,y,24,22,5,CAN[i],4.5)+r_(x+5,y+7,14,5,2,'#ffffffaa')
        if lit[i]>0: g+=f'<rect x="{x-4}" y="{y-4}" width="32" height="30" rx="8" fill="#ffffff" opacity="{lit[i]*.62:.2f}"/>'
    g+=R(142,62,42,28,8,O,0)+L('M157,69 V83 M169,69 V83','#7df0a0',6)
    for i in range(4): g+=E(153+(i%2)*20,106+(i//2)*20,7 if i!=press else 8.5,7 if i!=press else 8.5,'#fff1c9' if i!=press else '#7df0a0',4)
    g+=R(16,156,168,24,9,O,0)
    if out>0: g+=clip('<rect x="16" y="150" width="168" height="34" rx="9"/>',G(can('#4487f5'),30+out*56,168,.62,r=90+out*260))
    g+=G(r_(20,159,160,18,6,'#7a3a55')+r_(26,162,148,5,2,'#a85a74'),0,0,f'1,{1-.82*flap:.3f}',ox=100,oy=159)
    s=box(4,8,192,188,26,'#ef4f5f',g)
    h=r_(0,0,200,60,0,C)+r_(0,42,200,12,0,CS)+eye2(100,31,36,.95,shut)
    s+=G(clip('<path d="M4,52 V30 Q4,4 30,4 H170 Q196,4 196,30 V52Z"/>',h)+P('M4,52 V30 Q4,4 30,4 H170 Q196,4 196,30 V52Z','none',8),0,-hop)
    return G(s,shake) if shake else s
def runner(m,i,n):
    if m=='idle': u=i/(n-1); return squash(vend([max(0,1-abs(u*12-1.5-(k%3)-(k//3)*1.2)) for k in range(9)],shut=i==n-1),.016*ss(u))
    u=i/(n-1)
    if m=='match': return squash(vend([1 if k==4 and u<.4 else 0 for k in range(9)],press=1 if .08<u<.4 else -1,flap=kf(u,[(0,0),(.35,0),(.5,1),(.8,1),(1,0)]),out=clamp((u-.3)/.4) if u<.95 else 0,hop=kf(u,[(0,0),(.25,14),(.5,-2),(.7,3),(1,0)])),kf(u,[(0,0),(.12,-.05),(.45,.09),(.7,-.03),(1,0)]))
    w=kf(u,[(0,0),(.1,1),(.5,1),(.62,0),(1,0)])
    s=vend([sin(clamp((u-.04-k*.045)/.3)*pi) for k in range(9)],press=int(u*24)%4 if u<.55 else -1,flap=w,hop=kf(u,[(0,0),(.12,10),(.5,7),(.64,-3),(1,0)]),shake=2.4*w*sin(u*62))
    e=''
    for k in range(9):
        a=clamp((u-.10-k*.04)/.16); q=1-(1-a)**3; z=clamp((u-.82)/.16)
        if a>0 and z<1:
            an=(-180+k*22.5)*pi/180; e+=G(can(CAN[k]),100+cos(an)*142*q*(1-z*.6),96+sin(an)*(132*q)*(1-z*.6),(.3+.72*q)*(1-.7*z)*(1+.16*sin(clamp((u-.55-k*.02)/.12)*pi)),r=(k-4)*7*q,op=1-z)
    return e+squash(s,kf(u,[(0,0),(.08,.07),(.2,-.04),(.5,-.02),(.64,.06),(.8,-.02),(1,0)]))
# ---- 서빙 로봇 ----
MINT,MINTD='#4fc3b8','#2f8f8a'
def omu(steam=None):
    s=E(0,16,54,11,'#ffffff',6)+P('M-41,14 Q-40,-26 0,-28 Q40,-26 41,14 Q0,22 -41,14Z','#ffc93c',6)+p_('M-37,10 Q0,14 37,2 Q38,8 37,12 Q0,19 -37,12Z','#e8a71c')
    return s+L('M-20,-4 q8,-14 16,-2 t16,-3','#ef4458',7)
def face(look=0,shut=0,happy=0,ding=0):
    c='#8ff3ff'; g=R(22,20,156,48,20,'#26314f',0)
    if happy>.5: g+=L('M60,49 q10,-14 20,0 M120,49 q10,-14 20,0',c,7)
    elif shut: g+=L('M61,45 h18 M121,45 h18',c,6)
    else: g+=E(70+look,44,9.5,12.5,c)+E(130+look,44,9.5,12.5,c)
    return g+E(42,54,7,4.5,'#ff8fa8')+E(158,54,7,4.5,'#ff8fa8')
def bell(r=0): return G(E(0,2,20,5,MINTD,6)+P('M-16,0 Q-16,-17 0,-17 Q16,-17 16,0Z','#ffd257',6)+E(0,-20,4.5,4.5,'#ffd257',4),100,2,1,r=r)
def robot(t=0,food=0,foodup=0,look=0,shut=0,happy=0,ring=0,tilt=0,fop=1,st=''):
    s=G(bell(12*sin(ring*30)*(1 if ring else 0)),0,0)
    s+=r_(14,76,172,92,0,'#cfe9e6')+r_(14,76,172,20,0,'#a9d3cf')+R(10,72,16,90,6,MINT,6)+R(174,72,16,90,6,MINT,6)+st
    f=G(omu(),100,128-foodup,1+food*.12,op=fop)
    s+=box(4,4,192,78,26,C,r_(0,72,200,12,0,CS)+face(look,shut,happy))
    s+=(f if foodup<=30 else '')
    for x in(50,150): s+=E(x,183,15,14,'#3a3550',6)+L(f'M{x},184 l{6*cos(t*2*pi):.1f},{6*sin(t*2*pi):.1f}','#cfd6e4',4)
    s+=R(16,141,168,12,6,'#e9eef8',6)+box(4,150,192,30,12,MINT,r_(0,169,200,14,0,MINTD)+E(100,162,5,5,'#ffd257'))
    return f'<g transform="rotate({tilt:.2f} 100 196)">'+s+'</g>'+(f if foodup>30 else '')
def marathon(m,i,n):
    if m=='idle': u=i/(n-1); return squash(robot(u*.5,look=7*sin(u*2*pi),shut=i==n-1),.014*ss(u))
    u=i/(n-1)
    if m=='match':
        st=''.join(puff(56+j*44,112-46*clamp((u-.15-j*.06)/.5),.3+.35*u,sin(clamp((u-.15-j*.06)/.5)*pi)) for j in range(3) if 0<(u-.15-j*.06)/.5<1)
        return squash(robot(u,food=sin(clamp((u-.1)/.5)*pi)*1.2,foodup=kf(u,[(0,0),(.1,-3),(.35,20),(.6,-2),(.75,3),(1,0)]),ring=clamp((u-.15)/.6)*(1-clamp((u-.8)/.1)),happy=1 if .15<u<.8 else 0,st=st),kf(u,[(0,0),(.12,.06),(.35,-.05),(.6,.06),(.8,-.02),(1,0)]))
    up=kf(u,[(0,0),(.12,-4),(.36,176),(.70,170),(.84,190),(1,190)]); back=u>.86
    s=robot(u*3,food=1.6*clamp((up-20)/100),foodup=kf(u,[(0,0),(.86,-60),(.95,4),(1,0)]) if back else up,fop=clamp((u-.86)/.05) if back else 1-clamp((u-.74)/.10),ring=clamp((u-.05)/.6)*(1-clamp((u-.66)/.05)),happy=1 if .12<u<.86 else 0,tilt=kf(u,[(0,0),(.1,-6),(.3,7),(.5,-4),(.7,3),(.85,0),(1,0)]))
    e=''.join(spark(100+x,-34+y,.55*sin(clamp((u-.3-d)/.34)*pi)) for x,y,d in((-86,10,0),(84,-14,.07),(-52,-44,.14),(56,-52,.2)) if 0<(u-.3-d)/.34<1)
    return squash(s,kf(u,[(0,0),(.1,.09),(.25,-.05),(.4,.05),(.6,-.02),(.9,.03),(1,0)]))+e
WHO=dict(navigator=navigator,artisan=artisan,wall=wall,sewer=sewer,retro=retro,alchemist=alchemist,runner=runner,marathon=marathon)
N=dict(idle=16,match=19,ability=37); IDLE_LOOP=dict(navigator=36)
VB=(-160,-240,520,500); SC=.75
def frames(id,m):
    n=IDLE_LOOP.get(id,16) if m=='idle' else N[m]; return [WHO[id](m,i,n) for i in range(n)]
def render(ids,modes=('idle','match','ability')):
    J=[]
    for id in ids:
        for m in modes:
            F=frames(id,m); c=8; w,h=int(VB[2]*SC),int(VB[3]*SC); r=-(-len(F)//c)
            J.append(dict(svg=f'<svg xmlns="http://www.w3.org/2000/svg" width="{w*c}" height="{h*r}">'+''.join(f'<svg x="{i%c*w}" y="{i//c*h}" width="{w}" height="{h}" viewBox="{VB[0]} {VB[1]} {VB[2]} {VB[3]}">{f}</svg>' for i,f in enumerate(F))+'</svg>',out=f'an_{id}_{m}.png',w=w*c,h=h*r))
    json.dump(J,open('an.json','w')); subprocess.run(['node','render.js','an.json'],check=True)
if __name__=='__main__':
    ids=sys.argv[1:] or list(WHO); render(ids)
    from PIL import Image
    w,h=int(VB[2]*SC),int(VB[3]*SC); z=.44; W0,H0=int(w*z),int(h*z); o=Image.new('RGB',(W0*13,H0*len(ids)),'#1c1d2d')
    for r,id in enumerate(ids):
        for c,(m,i) in enumerate([('idle',0),('idle',10),('match',4),('match',8)]+[('ability',k) for k in(3,7,11,15,18,22,26,30,34)]):
            im=Image.open(f'an_{id}_{m}.png').convert('RGBA').crop((i%8*w,i//8*h,(i%8+1)*w,(i//8+1)*h)).resize((W0,H0),Image.LANCZOS); o.paste(im,(c*W0,r*H0),im)
    o.save('an.png')
