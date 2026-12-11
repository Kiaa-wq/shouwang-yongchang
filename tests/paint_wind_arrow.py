"""Bake the independent gold-wind sprites and pose-aligned bow rim/string masks."""
from pathlib import Path
import math
import numpy as np
from PIL import Image, ImageFilter

ROOT = Path(__file__).resolve().parents[1] / "Game/assets/images"
OUT = ROOT / "effects/bow"
W,H = 224,168
Y,X = np.mgrid[:H,:W]
x,y = X-112,84-Y
TAU=math.tau
clip=lambda a: np.clip(a,0,1)

def color(light, mist=0):
    light=clip(light)
    glow=np.asarray(Image.fromarray(np.uint8(light*255)).filter(ImageFilter.GaussianBlur(3.4)))/255
    energy=clip(light+.26*glow)
    mist=clip(mist)*(1-energy)
    alpha=clip(light*1.6+glow*.85+mist)
    stops=[0,.18,.44,.70,1]
    colors=np.array([[183,89,19],[255,130,21],[255,182,69],[255,226,146],[255,252,230]])
    rgb=[(np.interp(energy,stops,colors[:,i])*(alpha-mist)+c*mist)/(alpha+1e-8)
         for i,c in enumerate([157,182,201])]
    return Image.fromarray(np.uint8(np.dstack([*rgb,255*alpha])))

def line(dist,width):
    return np.exp(-np.square(dist/np.maximum(.13,width)))

from typing import NamedTuple


class BowPose(NamedTuple):
    # Pixel coordinates in the unscaled, right-facing 512 x 384 character cel.
    grip_hand: tuple
    draw_hand: tuple
    upper_tip: tuple
    lower_tip: tuple
    bow_center: tuple
    string_top: tuple
    string_nock: tuple
    string_bottom: tuple
    arrow_tail: tuple | None
    arrow_head: tuple | None


# The same painting can occupy several animation cels. None means the original
# painting shows no nocked arrow; in those poses only the arrow rest can glint.
GROUND = [
    BowPose((316,251),(237,284),(295,178),(298,314),(317,248),(294,191),(294,249),(297,303),None,None),
    BowPose((302,256),(263,271),(292,184),(296,314),(304,249),(288,198),(289,250),(292,301),None,None),
    BowPose((332,231),(266,228),(320,165),(323,291),(333,227),(316,174),(267,228),(318,283),None,None),
    BowPose((333,231),(263,219),(321,165),(323,291),(334,228),(316,173),(263,220),(318,282),(264,219),(353,219)),
    BowPose((333,232),(249,216),(325,165),(326,291),(335,229),(321,177),(321,229),(321,279),None,None),
]
AIR = [
    BowPose((315,233),(265,250),(291,164),(313,291),(317,229),(289,176),(301,231),(310,282),None,None),
    BowPose((317,232),(261,229),(282,162),(305,290),(319,226),(280,177),(259,230),(300,285),None,None),
    BowPose((328,231),(247,228),(296,160),(308,289),(330,225),(293,173),(247,231),(302,286),(250,228),(337,222)),
    BowPose((329,232),(229,233),(300,158),(313,295),(331,227),(298,175),(301,230),(307,287),None,None),
]
# Frame-to-pose maps, in the renderer's original playback order.
DRAW_TRACKS = {
    'attack': (GROUND, [0,1,1,2,2,3,3,4,4,4,4,1,1,1,0,0], 7),
    'air': (AIR, [0,0,1,1,1,2,2,2,3,3,3,3,3,0,0,0], 8),
}


def draw_masks(p, alpha, cel, release, launch):
    xx, yy = X+160, Y+152
    top, bottom = p.upper_tip[1], p.lower_tip[1]
    gx, gy = p.bow_center
    rows = np.arange(H)+152
    # Follow the silhouette only in the bow's column. Bridge the hand/shaft
    # intersection, then cut the hand back out so the fingers stay in front.
    edge = np.zeros(H)
    for i, row in enumerate(alpha):
        wood = np.flatnonzero((row>100) & (xx[i]>=min(p.upper_tip[0],p.lower_tip[0])-10))
        edge[i] = wood[-1]+160 if len(wood) else gx
    clear = (rows>=top)&(rows<=bottom)&(abs(rows-gy)>15)
    edge = np.interp(rows,rows[clear],edge[clear])[:,None]
    along = np.where(yy<gy,(yy-top)/(gy-top),(bottom-yy)/(bottom-gy))
    phase = min(1,(cel+.5)/release)
    pulse = np.exp(-((along-phase)/.17)**2)
    hx,hy = p.grip_hand
    hand = clip(((xx-hx)/9)**2+((yy-hy)/10)**2-.9)
    limb = line(xx-edge+1.3,1.35)*(.61+.46*pulse)
    limb *= clip(along*15)*hand*(alpha/255)

    sx,sy=p.string_top; nx,ny=p.string_nock; ex,ey=p.string_bottom
    ray=np.interp(yy,[sy,ny,ey],[sx,nx,ex])
    tension=line(xx-ray,.95)*((yy>=sy)&(yy<=ey))
    # Keep only the exposed string. On the artwork a strand has transparent
    # pixels on either side; sleeves, wood, skin and torso do not.
    clear_side = np.maximum(np.roll(alpha,4,axis=1),np.roll(alpha,-4,axis=1))
    tension *= 1-clip((clear_side.astype(float)-36)/154)
    tension *= clip(np.hypot(xx-p.draw_hand[0],yy-p.draw_hand[1])/3-.6)*hand

    light=np.zeros_like(limb)
    mist=np.zeros_like(limb)
    if 3<=cel<release:
        if p.arrow_head:
            tx,ty=p.arrow_head
            ax,ay=p.arrow_tail
            dist=np.hypot(tx-ax,ty-ay)
            ux,uy=(tx-ax)/dist,(ty-ay)/dist
            fwd=(xx-tx)*ux+(yy-ty)*uy
            side=-(xx-tx)*uy+(yy-ty)*ux
            # A moving glint travels down the exposed front of the shaft only.
            shaft=line(side,.70)*line(fwd+12*(1-phase),8)*((fwd<=0)&(fwd>=-16))
            behind=clip((4-fwd)/17)
            vee=line(abs(side)-behind*4,.75)*np.sin(np.pi*behind)
            mist=.48*vee
            light=shaft*.7+vee*.59+line(fwd,7)*line(side,.9)+.64*line(fwd,1)*line(side,3)
        else:
            # With no visible arrow in this cel, place the first glint at the
            # front edge of the shelf along the line to the actual launch point.
            tx,ty=gx+5,gy-6
            ang=math.atan2(launch[1]-ty,launch[0]-tx)
            u=(xx-tx)*math.cos(ang)+(yy-ty)*math.sin(ang)
            v=-(xx-tx)*math.sin(ang)+(yy-ty)*math.cos(ang)
            light=.64*line(u,3)*line(v,.8)
    return color(limb+light,mist), color(tension)


def poses():
    import re
    atlas=Image.new('RGBA',(W*16,H*4))
    muzzle_table=(ROOT.parents[1]/'weapon-muzzles.lua').read_text('utf-8')
    for mode,(key,(anchors,indices,release)) in enumerate(DRAW_TRACKS.items()):
        # Read the original 16 launch anchors; use the inverse of the renderer's
        # muzzle-to-world conversion to put them in the same cel coordinate system.
        entry=next(row for row in muzzle_table.splitlines() if f'["bow/{key}"]' in row)
        launches=[(256+float(u)-128,376-(208-float(v))) for u,v in
                  re.findall(r'\{([\d.]+),([\d.]+)\}',entry)]
        assert len(launches)==len(indices)==16
        source=Image.open(ROOT/('characters/chen/bow/'+key+'.png')).convert('RGBA')
        for cel,idx in enumerate(indices):
            left,top=cel%4*512+160,cel//4*384+152
            alpha=np.asarray(source.crop((left,top,left+W,top+H)))[:,:,3]
            limb,string=draw_masks(anchors[idx],alpha,cel,release,launches[cel])
            atlas.paste(limb,(cel*W,mode*2*H))
            atlas.paste(string,(cel*W,(mode*2+1)*H))
    atlas.save(OUT/'bow-draw.png')

def wind(t):
    # The release sprite is centered on the projectile's spawn point.
    # Confine every stroke to the forward half; there is no orbit behind the hand.
    lead=9+86*t
    u=(x-lead+36)/43
    span=clip(u)*clip(1-u)*4
    z=np.zeros(x.shape)
    haze=z.copy()
    for side in (-1,1):
        center=side*(4+16*t+11*np.sin(np.pi*clip(u))*(1-.5*t))
        z=np.maximum(z,line(y-center,.8+1.0*span)*span*(.94-.56*t))
        haze=np.maximum(haze,line(y-center-side*2,1.9)*span*.26)
    forward=clip(x/9)
    return color(z*forward,haze*forward)


def wave(t):
    dx,dy=x/56,y/73
    a=np.arctan2(dy,dx);r=np.hypot(dx,dy)
    strength=.42+.58*(.5+.5*np.cos(2*a+.7-t*3))**2
    gaps=clip((np.cos(3*a+t*4)+1.8-1.8*t)*2)
    ridge=line(r-1,.012+strength*.019)*strength*gaps
    return color(ridge+.16*line(r-.966,.016)*gaps,.16*line(r-.94,.053)*gaps)

def flight(k,trail):
    phase=k*TAU/8
    u=(204-X)/197
    s=clip(u)
    z=np.zeros(x.shape);haze=z.copy()
    for i,(lane,end,width) in enumerate([(.87,.91,2.7),(-.68,1,2),(.28,.76,1.7),(-.23,.84,1.4)]):
        spread=np.sin(np.pi*s)**.8
        center=(lane*34+9*np.sin(9*s-phase+i*2.4))*spread
        taper=clip((end-s)*5)*clip((s+.02)*9)
        width=width*(.4+.64*np.sin(s*8-phase+i)**2)
        shear=np.sin(11*s-phase+i*1.6)
        z=np.maximum(z,line(y-center,width*(1.3+.48*shear))*taper*(1-.53*s)*(.93-.07*i))
        # Knifelike splits on the leading shoulders of the slipstream.
        fork=center+(2+9*s)*np.sin(np.pi*s+i*.85)
        z=np.maximum(z,line(y-fork,.92)*taper*clip(shear-.16)*.7)
        haze=np.maximum(haze,line(y-center-4,3.4)*taper*(.25+.19*s))
    if not trail:
        wing=34*s+3*np.sin(5*s-phase)*s
        bevel=line(abs(y)-wing,1.7+2.2*s)*clip(1-s*1.38)
        # Open swallowtail facets grow behind a needle point, leaving the shaft visible.
        head=clip(1-abs(y)/(10*s+.18))*clip((.36-s)*16)
        head*=.68+.31*np.cos(11*s-phase)*np.sign(y)
        z=bevel+.32*z+head+line(y,1.0)*clip(1-s*4)
    mask=(u>=0)&(u<1)
    light=z*mask
    if not trail:
        pin=line(y,.70)*clip(1-(X-204)/15)*((X>=204)&(X<=219))
        light=np.maximum(light,pin)
    return color(light,haze*mask)

def burst(k,n,impact):
    t=k/(n-1)
    px=x if impact else X-60
    z=np.zeros(x.shape)
    spokes=23 if impact else 15
    for i in range(spokes):
        angle=(i*2.39996 if impact else (i/(spokes-1)-.5)*3.88)+.12*np.sin(i*11)
        co,si=np.cos(angle),np.sin(angle)
        u=px*co+y*si; v=-px*si+y*co
        length=(29+36*(.5+.5*np.sin(i*32.71)))*(1+.35*max(0,co))*(.68+.38*np.sin(np.pi*t))
        s=clip(u/length)
        fade=clip((1-s)*3)*clip(1.6+s*1.6-2.6*t)
        z=np.maximum(z,line(v,(1-s)**.85*(2.8+i%4)+.16)*fade*(.82+.18*co)*((u>=0)&(u<length)))
    spike=line(y,1.35+1.8*(1-clip(px/134)))*clip(1-px/(98 if impact else 147))*((px>=0)&(px<147))
    core=np.exp(-np.hypot(px*.9,y)/6.2)
    return color((z+core*1.7+spike*.85)*(1-t**2))

def main():
    OUT.mkdir(exist_ok=True,parents=True)
    poses()
    atlas=Image.new('RGBA',(12*W,7*H))
    for row,count in enumerate([8,8,8,8,8,1,12]):
        for k in range(count):
            t=k/max(1,count-1)
            if row==0: im=wind(k/8)
            elif row==1: im=burst(k,count,False)
            elif row==2: im=wave(t)
            elif row in (3,4): im=flight(k,row==4)
            elif row==5: im=color(clip(1-abs(x)/80-abs(y)/8)**.72)
            else: im=burst(k,count,True)
            atlas.paste(im,(W*k,H*row))
    atlas.save(OUT/'wind-arrow.png')

if __name__=='__main__':
    main()
