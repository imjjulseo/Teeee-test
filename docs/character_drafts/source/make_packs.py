# 충전 묶음 그림. python3 make_packs.py → pack_*.png (게임에는 240×180으로 줄여 assets/ui/packs/)
import json,subprocess,math,random
O='#12121c'
# 작은 알갱이: 원본 크기 ±10
DEFS='''<defs>
<g id="gem"><path d="M0,-13 L11,0 L0,13 L-11,0Z" fill="#0b9cf6" stroke="#12121c" stroke-width="3.400" stroke-linejoin="round"/>
<path d="M0,-12.500 L-10.500,0 L-4.200,0Z" fill="#35dcf7"/><path d="M0,-12.500 L4.200,0 L10.500,0Z" fill="#9b52f7"/><path d="M-10.500,0 L-4.200,0 L0,12.500Z" fill="#17c9f7"/><path d="M-4.200,0 L4.200,0 L0,12.500Z" fill="#c9f4ff"/><path d="M4.200,0 L10.500,0 L0,12.500Z" fill="#0a78e2"/><path d="M-6,-3 L-3,-6" stroke="#fff" stroke-width="2.200" stroke-linecap="round"/></g>
<g id="coin"><path d="M-11,-1 A11,8.500 0 0 1 11,-1 L11,2.500 A11,8.500 0 0 1 -11,2.500Z" fill="#e07a08" stroke="#12121c" stroke-width="3.400"/><ellipse cy="-1" rx="11" ry="8.500" fill="#ffcb1f"/><ellipse cy="-1" rx="6.500" ry="4.700" fill="none" stroke="#f09a10" stroke-width="2.200"/><path d="M-7,-3.500 Q-5,-6.500 -1.500,-7.200" stroke="#fff3b8" stroke-width="2" stroke-linecap="round" fill="none"/></g></defs>'''
def u(k,x,y,s=1,r=0): return f'<use href="#{k}" transform="translate({x:.1f},{y:.1f}) rotate({r:.0f}) scale({s:.2f})"/>'
def spark(x,y,s): return f'<path transform="translate({x},{y}) scale({s})" d="M0,-12 Q2,-2 12,0 Q2,2 0,12 Q-2,2 -12,0 Q-2,-2 0,-12Z" fill="#fff" stroke="{O}" stroke-width="3" paint-order="stroke"/>'
def P(d,f,sw=5,ex=''): return f'<path d="{d}" fill="{f}" stroke="{O}" stroke-width="{sw}" stroke-linejoin="round" stroke-linecap="round" {ex}/>'
def L(d,c,w,ex=''): return f'<path d="{d}" fill="none" stroke="{c}" stroke-width="{w}" stroke-linecap="round" stroke-linejoin="round" {ex}/>'
def heap(k,cx,base,rows,dx=17,dy=12.5,s=1,seed=1,flat=1.0):
    "아래로 갈수록 넓어지는 더미. 위(뒤)부터 그려 앞이 덮는다. rows = 줄마다 개수(위부터)"
    R=random.Random(seed); o=''; top=base-dy*(len(rows)-1); W=max(rows)*dx/2
    o+=f'<path d="M{cx-W+dx*.4},{base} L{cx-rows[0]*dx/2+dx*.3},{top} L{cx+rows[0]*dx/2-dx*.3},{top} L{cx+W-dx*.4},{base}Z" fill="{O}"/>'
    for r,n in enumerate(rows):
        idx=list(range(n)); R.shuffle(idx)
        for i in idx:
            x=cx+(i-(n-1)/2)*dx+R.uniform(-2.2,2.2); y=top+r*dy+R.uniform(-2,2)+abs(i-(n-1)/2)**1.6*.7*flat
            o+=u(k,x,y,s*R.uniform(.92,1.12),R.uniform(-9,9) if k=='gem' else R.uniform(-34,34))
    return o
def pile(k):
    g='<ellipse cx="120" cy="156" rx="88" ry="9" fill="#00000022"/>'
    return g+heap(k,120,147,[2,4,5,6,7],dx=20,dy=16,s=1.25,seed=4,flat=.35)+u(k,40,154,1.15,16)+u(k,201,153,1.2,-14)+spark(174,62,.95)+spark(62,80,.7)
def bojagi(k):
    c,d,dd,l='#e8c999','#d3ab78','#ab8052','#f5e1bd'
    s='<ellipse cx="120" cy="169" rx="88" ry="8" fill="#00000022"/>'
    # 뒤 자락: 더미 뒤로 살짝 보이는 천
    s+=P('M46,92 Q58,66 92,60 L120,44 L148,60 Q182,66 194,92Z',d)
    s+=heap(k,120,98,[2,4,6,7,8],dx=17,dy=12.5,s=1.06,seed=7,flat=.35)
    body='M40,88 Q14,148 58,165 Q120,177 182,165 Q226,148 200,88 Q162,108 120,108 Q78,108 40,88Z'
    s+=f'<clipPath id="bd"><path d="{body}"/></clipPath><path d="{body}" fill="{c}"/><g clip-path="url(#bd)"><path d="M10,134 Q44,158 120,158 Q196,158 230,134 V190 H10Z" fill="{d}"/>'
    s+=L('M90,112 Q82,134 92,156 M150,112 Q158,134 148,156 M44,140 Q54,156 74,164 M196,140 Q186,156 166,164',dd,2.8)+'</g>'+P(body,'none')
    # 바깥으로 접혀 늘어진 귀퉁이 셋 (왼쪽 · 오른쪽 · 앞)
    def flap(pts,stitch): return P(pts,l)+L(stitch,dd,2.3,'stroke-dasharray="4.500 5"')
    s+=flap('M40,88 Q30,84 26,92 Q14,118 6,146 Q40,140 78,103 Q58,98 40,88Z','M34,97 Q24,118 18,136 Q42,128 62,106')
    s+=flap('M200,88 Q210,84 214,92 Q226,118 234,146 Q200,140 162,103 Q182,98 200,88Z','M206,97 Q216,118 222,136 Q198,128 178,106')
    s+=flap('M80,102 Q120,112 160,102 Q150,128 122,152 Q118,154 116,151 Q90,128 80,102Z','M92,111 Q120,117 148,111 Q138,127 119,142 Q101,127 92,111')
    return s+spark(184,42,.9)+spark(54,48,.65)
def cart(k):
    m,md='#dfe5f2','#9aa6c0'
    s='<ellipse cx="136" cy="170" rx="80" ry="7" fill="#00000022"/>'
    s+=L('M70,62 H214 M70,62 L66,74 M214,62 L218,74',O,9)+L('M70,62 H214 M70,62 L66,74 M214,62 L218,74',md,4)
    s+=heap(k,140,76,[3,5,6,8],dx=16.5,dy=12.5,s=1.04,seed=3,flat=.35)
    inside='M66,74 L218,74 L202,128 L82,128Z'
    s+=f'<clipPath id="in"><path d="{inside}"/></clipPath><path d="{inside}" fill="#23263c"/><g clip-path="url(#in)">'+heap(k,141,130,[9,9,9,9,8],dx=16.5,dy=12.5,s=1.04,seed=9,flat=0)+'</g>'
    # 철망
    wires=[f'M{66+152*t:.1f},74 L{82+120*t:.1f},128' for t in(.125,.25,.375,.5,.625,.75,.875)]+['M70.500,92 H213.500','M76,110 H207.500']
    s+=L(' '.join(wires),O,5.6)+L(' '.join(wires),m,2.6)
    fr='M22,40 H40 Q46,40 48,47 L72,134 Q74,144 84,144 H200'
    s+=L(inside,O,11)+L(inside,m,5.4)+L(fr,O,13)+L(fr,m,6.4)+L('M50,54 L74,140',md,2)
    s+=''.join(f'<circle cx="{x}" cy="{y}" r="6" fill="#ef4458" stroke="{O}" stroke-width="4"/>' for x,y in((218,74),(202,128)))
    s+=L('M12,40 H34',O,17)+L('M12,40 H34','#ef4458',10)+L('M13,38 H28','#ff9aa5',2.6)
    for x in(92,190): s+=L(f'M{x},146 V152',O,11)+L(f'M{x},146 V152',md,5)+f'<circle cx="{x}" cy="160" r="10" fill="#3a3d55" stroke="{O}" stroke-width="5"/><circle cx="{x}" cy="160" r="3.600" fill="{m}"/>'
    return s+spark(206,34,.95)+spark(92,34,.65)
def truck(k):
    c,cd,cl='#f0475b','#b52a3c','#ff8792'
    s='<ellipse cx="120" cy="170" rx="112" ry="7" fill="#00000022"/>'
    s+=heap(k,84,80,[3,5,6,7,8],dx=16.5,dy=12.5,s=1.04,seed=5,flat=.35)
    s+=P('M6,72 H164 L158,136 H16Z',c)+f'<path d="M12.500,116 H157.500 L156,133.500 H17.500Z" fill="{cd}"/>'+P('M2,66 H168 V79 H2Z',cl,4.6)
    s+=''.join(P(f'M{x},79 h9 v55 h-9Z',cl,3.6) for x in(36,80,124))
    s+=P('M162,58 H198 Q206,58 210,66 L222,94 Q234,98 234,110 V138 H162Z','#fbf0dc')+'<path d="M164.500,118 H231.500 V135.500 H164.500Z" fill="#e0cda8"/>'
    s+=P('M174,68 H195 Q199,68 201,72 L210,94 H174Z','#8fd8ff',4)+L('M181,88 L190,75','#fff',3.4)+L('M176,106 H186',O,4)+f'<rect x="222" y="106" width="11" height="10" rx="3" fill="#ffd23f" stroke="{O}" stroke-width="3"/>'
    s+=P('M4,134 H236 V146 H4Z','#4a4e69',4.6)
    for x in(40,82,194): s+=f'<circle cx="{x}" cy="150" r="17.500" fill="#2b2d42" stroke="{O}" stroke-width="5"/><circle cx="{x}" cy="150" r="8" fill="#dfe5f2"/><circle cx="{x}" cy="150" r="3" fill="#8390ac"/>'
    return s+spark(150,26,.95)+spark(18,36,.7)
def coins():
    # 낱개 더미 + 옆에 세운 동전 기둥
    def tower(x,y,n):
        o=''
        for i in range(n):
            yy=y-i*8; o+=f'<path d="M{x-17},{yy-3} V{yy+4} A17,7 0 0 0 {x+17},{yy+4} V{yy-3}Z" fill="{"#f0940f" if i%2 else "#ffb81c"}" stroke="{O}" stroke-width="3.600"/><ellipse cx="{x}" cy="{yy-3}" rx="17" ry="7" fill="#ffcb1f" stroke="{O}" stroke-width="3.600"/>'
        return o+f'<ellipse cx="{x}" cy="{y-(n-1)*8-3}" rx="9" ry="3.500" fill="none" stroke="#f09a10" stroke-width="2.200"/>'
    return '<ellipse cx="120" cy="156" rx="88" ry="9" fill="#00000022"/>'+tower(62,146,7)+tower(180,148,5)+heap('coin',121,148,[1,3,4,5,6],dx=20,dy=14.5,s=1.24,seed=6,flat=.2)+spark(172,72,.9)+spark(88,60,.7)
PK={'pack_gem_1':pile('gem'),'pack_gem_2':bojagi('gem'),'pack_gem_3':cart('gem'),'pack_gem_4':truck('gem'),'pack_coin_1':coins(),'pack_coin_2':bojagi('coin'),'pack_coin_3':cart('coin')}
if __name__=='__main__':
    J=[dict(svg=f'<svg xmlns="http://www.w3.org/2000/svg" width="240" height="180" viewBox="0 0 240 180">{DEFS}{b}</svg>',out=n+'.png',w=240,h=180,scale=2) for n,b in PK.items()]
    json.dump(J,open('packs.json','w')); subprocess.run(['node','render.js','packs.json'],check=True)
    from PIL import Image
    o=Image.new('RGBA',(480*4,720+140),'#f9f5ed')
    for i,n in enumerate(PK):
        m=Image.open(n+'.png').convert('RGBA'); o.alpha_composite(m,(i%4*480,i//4*360)); o.alpha_composite(m.resize((176,132),Image.LANCZOS),(20+i*200,724))
    o.save('packs.png')
