"""Paints the four materials that everything made or alive is of: metal, wood, cloth and clay. Without
Blender: python3 art/materials.py, with numpy and Pillow. It writes resources/textures/made.png.

One tile per kind, in the order of MADE in kit.py. Red and green say which way the surface leans,
blue what to multiply its color with, 128 being 1, and alpha where it is worn, dirty or open.
How each takes the light is in scripts/effects/materials.gdshaderinc.
"""
import os
import numpy as np
from PIL import Image

N=512; rng=np.random.default_rng(4)
fx=np.fft.fftfreq(N)[None,:]*N; fy=np.fft.fftfreq(N)[:,None]*N
Y,X=np.mgrid[0:N,0:N]/N
def noise(lo,hi=0,ax=1.,ay=1.,pw=1.):
    """tiling noise with waves around lo per tile; ax, ay stretch it"""
    f=np.sqrt((fx/ax)**2+(fy/ay)**2); s=np.exp(-(f/lo)**2) if not hi else np.exp(-((f-lo)/(hi))**2)
    v=np.fft.ifft2(np.fft.fft2(rng.standard_normal((N,N)))*s).real; return v/v.std()
def blur(v,k): return np.fft.ifft2(np.fft.fft2(v)*np.exp(-((fx**2+fy**2)*(k/N)**2*2*np.pi**2))).real
def n01(v): return (v-v.min())/(v.max()-v.min())
def pack(h,depth,tone,mask):
    gx=(np.roll(h,-1,1)-np.roll(h,1,1))*.5*N*depth; gy=(np.roll(h,-1,0)-np.roll(h,1,0))*.5*N*depth
    l=np.sqrt(gx*gx+gy*gy+1); a=np.stack([-gx/l*.5+.5,-gy/l*.5+.5,np.clip(tone*.5,0,1),np.clip(mask,0,1)],-1)
    return Image.fromarray((a*255+.5).astype('u1'),'RGBA')
def wrap(d): return (d+.5)%1-.5
T={}
# Metal is brushed along x, knocked in here and there, and rubbed bright in spots, most of all on
# the rims of its dents. In alpha .5 is plain, above it polished, and below it grimy.
brush=noise(150,0,.035,1.)*.55+noise(60,0,.03,1.)*.6+noise(22,0,.05,1.)*.35
def dents(n,lo,hi):
    h=np.zeros((N,N)); rim=np.zeros((N,N)); low=np.zeros((N,N))
    for _ in range(n):
        cx,cy,a=*rng.random(2),rng.random()*6.28; r=lo+(hi-lo)*rng.random()**2; dx=wrap(X-cx); dy=wrap(Y-cy)
        p=(dx*np.cos(a)+dy*np.sin(a))/r; q=(-dx*np.sin(a)+dy*np.cos(a))/(r*(.55+.4*rng.random())); d=np.hypot(p,q)*(1+.12*np.sin(3*np.arctan2(q,p)+a))
        m=np.clip(1-d*d,0,1); h-=m**1.6*r*.34; h+=np.exp(-((d-1.05)/.16)**2)*r*.05; low=np.maximum(low,m); rim=np.maximum(rim,np.exp(-((d-1.02)/.13)**2)*np.clip(.5+.8*np.sin(np.arctan2(q,p)+a*3),0,1))
    return h,rim,low
def spots(at): return np.clip((noise(5)+.45*noise(16)+.30*brush-at)*2.2,0,1)
sc=np.zeros((N,N))
for _ in range(45):
    x,y,a,l=rng.random(4); a=a*6.28; l=.03+.12*l
    for t in np.linspace(0,1,120): sc[int((y+np.sin(a)*l*t)%1*N)%N,int((x+np.cos(a)*l*t)%1*N)%N]=1
sc=blur(sc,.8); sc/=sc.max(); dent=noise(5)
# 0 brushed steel
h,rim,low=dents(18,.022,.075); gl=np.maximum(spots(1.35),np.maximum(rim*.9,sc*.7))
T['steel']=pack(brush*.00009+dent*.0010-sc*.0008+h,1,.97+.11*brush-.26*low+.12*gl,.5+.5*gl)
# 1 enamel over metal, chipped down to it. mask = bare
peel=noise(40); big=noise(6)+.55*noise(28)+.25*noise(90); bare=np.clip((big-2.05)*6,0,1)
k,_,low=dents(10,.025,.080)
T['enamel']=pack(peel*.00014+dent*.0016-blur(bare,1)*.004+k,1,1+.04*noise(4)+.03*peel-.16*low,bare)
# 2 riveted plates. mask = grime in the seams
def plates(rects,g=.006,riv=.055,rr=.011):
    h=np.zeros((N,N)); seam=np.zeros((N,N)); tone=np.ones((N,N))
    for x0,y0,w,hh in rects:
        dx=np.abs(wrap(X-x0-w/2)); dy=np.abs(wrap(Y-y0-hh/2)); ins=np.minimum(w/2-dx,hh/2-dy); m=ins>=0
        h[m]=np.clip(ins[m]/g,0,1)*.006; tone[m]=1+.12*(rng.random()-.5); seam[m]=np.exp(-ins[m]/.012)
        nx=max(2,round((w-.06)/.11)); ny=max(2,round((hh-.06)/.11))
        for i in range(nx):
            for j in range(ny):
                if i in(0,nx-1) or j in (0,ny-1):
                    cx=x0+.03+(w-.06)*i/(nx-1); cy=y0+.03+(hh-.06)*j/(ny-1); d=np.hypot(wrap(X-cx),wrap(Y-cy)); h+=np.sqrt(np.clip(1-(d/rr)**2,0,1))*.009; seam=np.maximum(seam,.7*np.exp(-np.abs(d-rr)/.004))
    return h,seam,tone
h,s,t=plates([(0,0,.5,.34),(.5,0,.28,.34),(.78,0,.22,.6),(0,.34,.3,.4),(.3,.34,.48,.26),(.3,.6,.7,.14),(0,.74,.62,.26),(.62,.74,.38,.26)])
ham=noise(22)
k,rim,low=dents(20,.028,.095); flat=1-np.clip(s*2,0,1); gl=np.maximum(spots(1.45),rim*.9)*flat
T['rivets']=pack(h+ham*.0004+dent*.0010+brush*.00009+k*flat,1,t*(1-.35*s)*(1-.28*low*flat)+.11*brush+.03*noise(12)+.08*gl,.5+.5*gl-.5*s*(1-gl))
# 3 planks along x. mask = gaps and nails
rows=8; h=np.zeros((N,N)); tone=np.zeros((N,N)); gap=np.zeros((N,N))
for r in range(rows):
    y0=r/rows; m=(Y>=y0)&(Y<y0+1/rows); d=np.minimum(Y-y0,y0+1/rows-Y); off=rng.random(); cut=np.minimum(np.abs(wrap(X-off)),np.abs(wrap(X-off-.45-.15*rng.random())))
    seed=noise(3,0,.35,1.); warp=noise(4,0,.5,2.)*.015
    ring=np.sin((Y*rows*2.2+warp*60+seed*.8)*6.28*1.3)*.5+.5; fine=noise(170,0,.03,1.)
    side=(wrap(X-off)>0)&(wrap(X-off)<.5); b=.84+.26*rng.random()+np.where(side,.12,0)
    e=np.minimum(d,cut); H=np.clip(e/.010,0,1)**.6*.011+ring*.0011+fine*.0005
    T0=b*(1-.30*ring**2)+.07*fine
    for k in range(2):
        kx,ky=rng.random(),y0+(.3+.4*rng.random())/rows; dk=np.hypot(wrap(X-kx)*.55,(Y-ky))*N; q=np.exp(-(dk/9)**2); T0=T0*(1-.55*q)+0; H-=q*.002
    g=np.exp(-e/.004)
    for s0 in (-.022,.022):
        for yy in (.28,.72):
            for c in (off,):
                dn=np.hypot(wrap(X-c-s0),Y-y0-yy/rows); g=np.maximum(g,(dn<.0065)*.8)
    h[m]=H[m]; tone[m]=T0[m]; gap[m]=g[m]
T['boards']=pack(h,1,tone*(1-.6*gap),gap)
# 4 one carved piece: grain along y, and facets of the knife
grain=noise(6,0,1.,.12); ring=np.sin((X*9+grain*.35)*6.28)*.5+.5; fine=noise(170,0,1.,.03)
P=rng.random((70,2)); D=np.sort(np.stack([np.hypot(wrap(X-px)*1.6,wrap(Y-py)) for px,py in P]),0); facet=D[0]
T['carved']=pack(facet**2*.75+ring*.0008+fine*.0004,1,1.04-.34*ring**3+.06*fine-.9*facet*.6+.05,np.exp(-(D[1]-D[0])/.006)*.6)
# 5 canvas: threads over and under, with a sewn seam. 6 wool: knitted soft
def weave(n,dep,fuzz):
    u,v=X*n,Y*n; over=((np.floor(u)+np.floor(v))%2); a=np.abs(np.sin(np.pi*u)); b=np.abs(np.sin(np.pi*v))
    hh=np.where(over>0,b**.6*(.55+.45*a),a**.6*(.55+.45*b)); return hh*dep+fuzz
f=noise(120); fold=noise(4)+.5*noise(8)
w=weave(64,.0042,f*.0005); seam=np.exp(-(wrap(Y-.5)/.012)**2); stitch=(np.abs(np.abs(wrap(Y-.5))-.022)<.0045)&((X*26)%1<.6)
T['canvas']=pack(w+fold*.007+seam*.006+blur(stitch*1.,1)*.006,1,.86+.22*n01(w)+.05*noise(20)+.05*noise(3)+blur(stitch*1.,.7)*.35-.0*seam,stitch*1.)
k=30; u=X*k; v=Y*k*1.3//1*1; vv=(Y*39)%1; uu=(X*30)%1; lean=np.abs(uu-.5)*2; kn=np.sin(np.pi*((vv+lean*.55)%1))**.7*np.sin(np.pi*uu*2%np.pi if False else np.pi*((uu*2)%1))**.5
T['wool']=pack(kn*.0085+f*.0010+fold*.007,1,.80+.26*kn+.05*f+.05*noise(5),n01(f))
# 7 clay: rolled and pressed smooth, with broad dents, a few thumbs that left their print, and
# strokes that joined one piece to the next. mask = prints
h=noise(4)*.0050+noise(9)*.0022; pr=np.zeros((N,N)); low=np.zeros((N,N))
for i in range(34):
    cx,cy,a,r=*rng.random(2),rng.random()*6.28,.034+.034*rng.random(); dx=wrap(X-cx); dy=wrap(Y-cy); p=(dx*np.cos(a)+dy*np.sin(a))/r; q=(-dx*np.sin(a)+dy*np.cos(a))/(r*1.35)
    d=np.hypot(p,q); m=np.clip(1-d**2,0,1); h-=m**1.5*.0085; h+=np.exp(-((d-1.08)/.22)**2)*.0024; low=np.maximum(low,m**1.5)
    if i%4==0:
        whorl=np.sin((np.hypot(p*1.0,q*.75+.35)+.05*np.sin(3*np.arctan2(q+.3,p)))*6.28*4.0); pr=np.where(m>.12,whorl*np.clip(m*2,0,1),pr)
for i in range(7):
    cx,cy,a=*rng.random(2),rng.random()*6.28; dx=wrap(X-cx); dy=wrap(Y-cy); p=dx*np.cos(a)+dy*np.sin(a); q=-dx*np.sin(a)+dy*np.cos(a)+.03*np.sin(p*20); h-=np.exp(-(q/.013)**2)*np.exp(-(p/.08)**4)*.0045
T['clay']=pack(h+pr*.0007,1,1+.04*noise(3)+.03*pr+n01(h)*.16-.02-.20*low,pr*.5+.5)
# 8 wet clay: smeared
sm=noise(6,0,1.,.45)
T['wet']=pack(sm*.0055+noise(14,0,1.,.6)*.0012,1,1+.07*sm+.05*noise(4),n01(sm))
# 9 bricks, 10 cut stones, 11 shingles, all of clay
def bricks(nx,ny,g,rough,rnd,shing=False):
    h=np.zeros((N,N)); tone=np.zeros((N,N)); gp=np.zeros((N,N))
    for r in range(ny):
        for c in range(nx):
            cx=(c+.5+.5*(r%2))/nx; cy=(r+.5)/ny; dx=np.abs(wrap(X-cx))*1.; dy=wrap(Y-cy); sx=.5/nx; sy=.5/ny
            m=(dx<=sx+1e-9)&(np.abs(dy)<=sy+1e-9); q=np.minimum(sx-dx,sy-np.abs(dy))
            H=np.clip(q/g,0,1)**.5*.014+rnd*(rng.random()-.5)*.012+ (np.clip((dy+sy)/(2*sy),0,1)*(-.020)+.01 if shing else 0)
            h[m]=H[m]; tone[m]=.86+.30*rng.random(); gp[m]=np.exp(-q[m]/(g*.45))
    return pack(h+noise(16)*.0017*rough+pr*.0004,1,(tone+.05*noise(10))*(1-.45*gp),gp)
T['bricks']=bricks(5,12,.012,1,.6); T['stones']=bricks(3,6,.020,1.5,1.); T['shingles']=bricks(8,10,.010,.8,.6,True)

# The hides of the player's units, and their raw muscle, all of clay. Each species has its own, so what
# sets them apart is large: a cell is half a tile, and from the game's camera only 27 pixels. mask says
# where the color changes: .5 is plain, below it turns dark and above it pale.
def cells(n,sx=1.,sy=1.,bend_=0.):
    """distance to the nearest and the second nearest of n points, and which one that is"""
    P=rng.random((n,2)); u=X+bend_*noise(5); v=Y+bend_*noise(5)
    D=np.stack([np.hypot(wrap(u-px)*sx,wrap(v-py)*sy) for px,py in P]); o=np.argsort(D,0)[:2]
    return np.take_along_axis(D,o[:1],0)[0],np.take_along_axis(D,o[1:],0)[0],o[0],P
def step_(v,a,b): t=np.clip((v-a)/(b-a),0,1); return t*t*(3-2*t)
def hide(h,tone,mask): return pack(h,1,tone,.5+.5*np.clip(mask,-1,1))
# 12 muscle: strings along y, in bundles, with sinew that shines through here and there
way_=noise(4,0,1.,.35)*.012; strings=np.abs(np.sin(np.pi*(X*34+way_*34+.25*noise(10,0,1.,.12)))); bundles=np.abs(np.sin(np.pi*(X*11+way_*11+.3)))
groove=1-step_(bundles,0,.42); pale_=step_(noise(16,0,1.,.10)+.5*noise(4),1.0,1.9)
T['muscle']=hide(strings**.7*.0030+bundles**.6*.0085,.80+.26*strings+.14*bundles,pale_*.75-groove*.95)
# 13 folds: thick hide that creases, as on something very old and heavy
a,b,_,_=cells(85,.75,1.35,.012); c,d,_,_=cells(420,.8,1.2,.006); deep_=np.exp(-((b-a)/.019)**1.5); fine=np.exp(-(d-c)/.005)
T['folds']=hide(np.clip((b-a)/.05,0,1)**.5*.013-fine*.0016+noise(9)*.0015,1.10-.42*deep_-.16*fine+.05*noise(6),.35*(1-deep_)*step_(noise(5),.3,1.4)-deep_*1.0-.25*fine)
# 14 warts: lumps of every size with pale heads, on blotched skin
h=noise(9)*.0015; head=np.zeros((N,N)); ring=np.zeros((N,N)); at_=[]
while len(at_)<120:
    x,y=rng.random(2); r=.011+.034*rng.random()**2.2
    if all(np.hypot((x-q[0]+.5)%1-.5,(y-q[1]+.5)%1-.5)>(r+q[2])*1.08 for q in at_): at_.append((x,y,r))
for x,y,r in at_:
    d=np.hypot(wrap(X-x),wrap(Y-y))/r; m=np.clip(1-d*d,0,1); h+=m**.6*r*.42; head=np.maximum(head,step_(m,.25,.75)); ring=np.maximum(ring,np.exp(-((d-1.08)/.20)**2))
blot=step_(noise(7)+.35*noise(16),.15,.45)
T['warts']=hide(h,1+.04*noise(12)+.12*head-.22*ring,head*.95-(1-head)*np.maximum(ring*.75,blot*.85))
# 15 scales: rows that lie over each other, each with a pale rim, darker towards the root
ny=16; nx=10; h=np.zeros((N,N)); tone=np.ones((N,N)); mask=np.zeros((N,N)); top=np.full((N,N),-9.)
for r in range(ny):
    for c in range(nx):
        cx=(c+.5*(r%2))/nx; cy=r/ny; dx=wrap(X-cx)/(.56/nx); dy=wrap(Y-cy)/(1.15/ny); q=np.where(dy>0,np.hypot(dx,dy),np.maximum(np.abs(dx),np.abs(dy)*.9)); m=(q<1)&(dy>top)
        k_=.85+.25*rng.random(); H=(1-np.clip(q,0,1)**3)*.004-dy*.0055; e=step_(q,.80,.97); root_=step_(-dy,.1,.8)
        top[m]=np.where(m,dy,top)[m]; h[m]=H[m]; tone[m]=(k_-.25*step_(q,.90,1.))[m]; mask[m]=(np.where(e>.5,.0,0)+.55*np.exp(-((q-.80)/.09)**2)*(dy>0)-.85*root_-.9*step_(q,.88,.98))[m]
T['scales']=hide(h,tone,mask)
# 16 stripes: dark bands around a limb that fork and end
band=np.sin(6.2832*(Y*15+.45*noise(3)+.22*noise(8))); gate=noise(6,0,.8,1.)*.34; s_=step_(band+gate,.10,.34); rim=np.exp(-((band+gate-.0)/.10)**2)
T['stripes']=hide(noise(9)*.0025+noise(5)*.004-s_*.0025,1.02+.04*noise(9)-.10*s_,rim*.55-s_)
# 17 spots: blotches with a dark rim and a dull middle, and freckles between them
a,b,o,P=cells(150,1,1,.007); r_=(.017+.019*rng.random(150))[o]; e=a/r_; blotch=1-step_(e,.88,1.02); core=1-step_(e,.45,.66)
a2,_,_,_=cells(500,1,1,.004); freckle=(1-step_(a2,.004,.007))*(e>1.35); halo=np.exp(-((e-1.20)/.11)**2)
T['spots']=hide(noise(5)*.004+noise(12)*.0012+blotch*.0035,1.02+.03*noise(10),halo*.6-np.maximum(blotch*(1-.35*core),freckle*.8))
# 18 patches: pieces of others, no two the same, sewn together with thick thread
P=[]
while len(P)<22:
    q=rng.random(2)
    if all(np.hypot(*((q-k+.5)%1-.5))>.165 for k in P): P.append(q)
u=X+.012*noise(5); v=Y+.012*noise(5); D=np.stack([np.hypot(wrap(u-px),wrap(v-py)) for px,py in P]); o=np.argmin(D,0); D=np.sort(D,0); gap=(D[1]-D[0])*.5; corner=D[2]-D[1]; seam=np.exp(-(gap/.008)**2); tint_=(rng.permutation(22)/21.*2-1)[o]
gx=np.roll(gap,-1,1)-np.roll(gap,1,1); gy=np.roll(gap,-1,0)-np.roll(gap,1,0)
along=np.where(np.abs(gx)>np.abs(gy),Y,X); thread=((along*30)%1<.34)&(gap<.021)&(gap>.0015)&(corner>.05); thread=blur(thread*1.,1.1)
T['patches']=hide(np.clip(gap/.03,0,1)**.6*.009+thread*.007+noise(7)*.002,1.02+.12*tint_-.30*seam*(1-thread)+.03*noise(12),np.where(thread>.35,-1.,tint_*.85-.9*seam))
# 19 veins: thin skin, stretched, with what runs below it
def river(lo,w): v=noise(lo)+.30*noise(lo*3); return np.exp(-(v/w)**2)
v1=river(3.2,.20)*step_(noise(2.5),-1.2,-.4); v2=river(7,.17)*step_(noise(4),-.5,.2); run=np.maximum(v1,.75*v2); mott=step_(noise(8),.5,1.6)
T['veins']=hide(run*.006+noise(5)*.004,1.03+.04*noise(6),.45*mott*(1-run)-run*.95)

MADE = ["steel", "enamel", "rivets", "boards", "carved", "canvas", "wool", "clay", "wet", "bricks", "stones", "shingles",
        "muscle", "folds", "warts", "scales", "stripes", "spots", "patches", "veins"]
sheet = Image.new("RGBA", (N, N * len(MADE)))
for i, name in enumerate(MADE):
    sheet.paste(T[name], (0, i * N))
sheet.save(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "resources", "textures", "made.png"), optimize=True)
