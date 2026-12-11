"""Bake transparent, right-facing ground handgonne effects. Every cell is 192 x 144."""
from pathlib import Path
import math
import numpy as np
from PIL import Image, ImageFilter

OUT = Path(__file__).resolve().parents[1] / "Game/assets/images/effects/handgonne/flame-pellet.png"
W, H, N = 192, 144, 8
Y, X = np.mgrid[:H, :W]
x, y = X - W/2, H/2 - Y
tau = math.tau
rng = np.random.default_rng(456)
clip = lambda a: np.clip(a, 0, 1)

# Unequal lengths and bends break the silhouette into tongues, detached tips and small forks.
muzzle = []
for i, angle in enumerate(np.linspace(-1.19, 1.16, 29)):
    angle += rng.uniform(-.05, .05)
    length = (57 + 105 * np.cos(angle)**3) * rng.uniform(.57, 1)
    muzzle.append((angle, length, rng.uniform(4, 10), rng.uniform(.75, 1.1)))
impact = [(i*tau/35 + rng.uniform(-.06, .06), rng.uniform(34, 69), rng.uniform(3, 9),
           rng.uniform(.75, 1.1)) for i in range(35)]

def fire(heat, alpha=None):
    levels = [0,.12,.30,.52,.73,.92,1.13]
    colors = np.array([[95,18,13],[190,40,13],[239,65,12],[255,129,4],
                       [255,189,40],[255,228,126],[255,249,229]])
    a = clip(heat*3.6) if alpha is None else clip(alpha)
    return np.uint8(np.dstack([*(np.interp(heat,levels,colors[:,i]) for i in range(3)),255*a]))

def jet(px, py, t, spokes, radial):
    field = np.zeros(x.shape)
    for i,(angle,length,width,power) in enumerate(spokes):
        angle += .028*np.sin(t*5+i)
        axis = px*np.cos(angle) + py*np.sin(angle)
        side = -px*np.sin(angle) + py*np.cos(angle)
        u = axis / (length*(.96+.04*np.sin(i+4*t)))
        s = clip(u)
        curve = s*((2+i%3)*np.sin(s*5+i-t*4)+1.3*np.sin(s*14+i+t*4))
        half = width*(1-s)**.63*(.82+.18*np.cos(10*s+i+4*t))
        profile = clip(1-abs(side-curve)/(half+.08))
        # Displaced strand tips thin and cool as the contact star breaks up.
        if radial:
            profile *= 1-clip((t-.45)*1.5)*clip(1.25-s*2)
        strand = profile**.52 * (1-.62*s) * power
        filament = np.exp(-((side-curve-half*.24)/(half*.22+.16))**2)
        strand += .27*filament*(1-.58*s)
        field = np.maximum(field, np.where((u>0)&(u<1), strand, 0))
        if i%3==1:
            # Small projectiles of burning powder separate from their parent tongue.
            flight = .76+.35*t
            shard = clip(1-abs(axis-length*flight)/5-abs(side-curve-4)/(1.15+i%2))
            field = np.maximum(field,shard*(.91-.26*t))
    radius = np.hypot(px if radial else np.where(px<0,px*1.8,px*.65), py)
    core = np.exp(-(radius/(13 if radial else 13.5))**1.5)
    glare=np.asarray(Image.fromarray(np.uint8(255*clip(field))).filter(ImageFilter.GaussianBlur(3.1)))/255
    return fire(field+1.25*core+.32*glare+.11*np.exp(-(radius/29)**2))

def stream(k, wrap):
    # Right endpoint stays attached; the phase travels from the projectile into the wake.
    origin, reach = (160,139) if wrap else (177,166)
    u = (origin-X)/reach
    s = clip(u)
    phase = tau*k/N
    energy = np.zeros_like(x,dtype=float)
    for j,lane in enumerate((-.92,-.40,.16,.81,.51,-.07,-.61)):
        spread = np.sin(np.pi*s)**.72 if wrap else (.08+.92*s**.65)
        wave = np.sin(10*s-phase+j*2.3)+.33*np.sin(18*s-phase*2+j)
        middle = spread*(lane*(49 if wrap else 38)+wave*(6+7*abs(lane)))
        # Broad knees narrow to points. Periodic pinches open clear gaps in the outer fringe.
        pulse = .50+.50*np.sin(12*s-phase+j*1.5)
        width = (8+j%3*2.2)*(1-s)**.75*(.30+.97*pulse)
        stripe = clip(1-np.abs(y-middle)/(width+.10))**.63
        end = .98-abs(lane)*.14-.065*(j%3)
        weight = clip((end-s)*8)*(1-.58*s)*(1.25-.34*abs(lane))
        if abs(lane)>.5:
            weight *= .30+.70*clip(1.7*pulse)
        energy = np.maximum(energy,stripe*weight)
    glow=np.asarray(Image.fromarray(np.uint8(255*clip(energy))).filter(ImageFilter.GaussianBlur(2.8)))/255
    energy+=.22*glow
    return fire(energy*((u>0)&(u<1)))

def paint(row,k):
    t = k/(N-1)
    if row in (0,6):
        return jet(X-22 if row==0 else x,y,t,muzzle if row==0 else impact,row==6)
    if row in (1,7):
        rx,ry = (39,62) if row==1 else (48,62)
        a=np.arctan2(y/ry,x/rx)
        r=np.hypot(y/ry,x/rx)
        wave=.014*np.sin(5*a+t*2)+.008*np.cos(11*a-t)
        d=r-1-wave
        light=.63+.24*np.cos(a-.7)+.15*np.sin(3*a+t)
        if row==7:
            crest=np.exp(-abs(d)*26)*(.25+.42*clip(np.sin(2*a+t*2)+.45))
            return fire(crest*.62,crest+.15*np.exp(-abs(d+.12)*12))
        return fire(light*np.exp(-abs(d)*48)+.23*np.exp(-abs(d)*12))
    if row==2:
        r=np.hypot(x/46,y/45)
        a=np.arctan2(y,x)
        edge=np.exp(-abs(r-.96)*19)*(.68+.41*np.cos(a-.55))
        highlight=np.exp(-((x-25)/10)**2-((y-28)/6)**2)
        metal=np.exp(-((y-11+.20*x)/7)**2)*clip(1-r**3)*.88
        return fire(edge+highlight+metal,clip(edge*1.6+highlight+metal*.95))
    if row in (3,8):
        return stream(k,row==8)
    if row==4:
        d=abs(x)/55+abs(y)/6
        return fire(clip(1-d)*1.5,clip((1-d)*4))
    xx,yy=(X-84)/40,(80-Y)/30
    density=np.zeros(x.shape)
    for j in range(6):
        z=j/6
        dx=xx-(-.65+z*1.5+.14*np.sin(4*z+t*3))
        dy=yy-(z*.9+t*.20)
        turb=.18*np.sin(xx*8+yy*3+t*3)+.14*np.cos(yy*10-xx*5-t*2)+.07*np.sin(xx*19+yy*14+t*3)
        density=np.maximum(density,clip(1-dx*dx/(.28+.32*z)-dy*dy/(.12+.3*z)+turb))
    shade=clip(.35+density*.42+.18*np.sin(xx*6+yy*5+2*t))
    return np.uint8(np.dstack([61+89*shade,57+81*shade,56+75*shade,145*density**1.35]))

if __name__=="__main__":
    atlas=Image.new("RGBA",(W*N,H*9))
    for row in range(9):
        for n in range(N):
            atlas.paste(Image.fromarray(paint(row,n)),(n*W,row*H))
    atlas.save(OUT)
