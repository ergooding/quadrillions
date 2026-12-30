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

MADE = ["steel", "enamel", "rivets", "boards", "carved", "canvas", "wool", "clay", "wet", "bricks", "stones", "shingles"]
sheet = Image.new("RGBA", (N, N * len(MADE)))
for i, name in enumerate(MADE):
    sheet.paste(T[name], (0, i * N))
sheet.save(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "resources", "textures", "made.png"), optimize=True)
