"""Paint the spear facets and open currents in raw, foot-registered U art space."""
from pathlib import Path
import math
import random
import re

from PIL import Image, ImageDraw, ImageFilter

GAME = Path(__file__).resolve().parents[1] / "Game"
DEST = GAME / "assets/images/characters/chen/spear/ice-dragon"
S = 3  # Antialias before reducing to the authored cel resolution.
W, H = 960, 384
PNG = Image.Resampling.LANCZOS

def canvas():
    return Image.new("RGBA", (W*S, H*S))

def poly(im, xy, color):
    ImageDraw.Draw(im).polygon([(round(x*S), round(y*S)) for x,y in xy], fill=color)

def curve(im, controls, width, color):
    """Taper both ends of an open brush stroke."""
    a,b,c,d=controls
    points=[]
    for j in range(81):
        t=j/80
        q=1-t
        x,y=[q**3*a[i]+3*q*q*t*b[i]+3*q*t*t*c[i]+t**3*d[i] for i in range(2)]
        dx,dy=[3*q*q*(b[i]-a[i])+6*t*q*(c[i]-b[i])+3*t*t*(d[i]-c[i]) for i in range(2)]
        length=max(.01,math.hypot(dx,dy))
        spread=width*math.sin(math.pi*t)**.89*(.66+.38*t)
        points.append(((x-spread*dy/length,y+spread*dx/length),(x+spread*dy/length,y-spread*dx/length)))
    poly(im,[l for l,r in points]+[r for l,r in reversed(points)],color)

def bloom(layer, radius, strength):
    glow=layer.filter(ImageFilter.GaussianBlur(radius*S))
    glow.putalpha(glow.getchannel("A").point(lambda a: round(a*strength)))
    glow.alpha_composite(layer)
    return glow

def spear(k,tx,ty):
    im=canvas()
    strength=(.07,.24,.47,.73,.89,1.,1.04,.16)[k]
    def face(vertices,color):
        poly(im,[(tx+x*strength,ty+y*strength) for x,y in vertices],color)
    # Separate wakes flank the socket; all primary facets converge on the weapon's axis.
    for side,tail,span in [(-1,-69,56),(1,-51,65)]:
        face([(tail,side*9),(12,side*5),(span,side*5),(4,side*13)],(44,137,228,100))
        face([(tail+12,side*10),(15,side*6),(span-5,side*5),(12,side*9)],(131,227,255,138))
    face([(-25,0),(8,-4),(28,-10),(22,-6),(71,-13),(58,-8),(96,-14),(129,-9),
          (147,-9),(188,0),(141,7),(110,9),(89,14),(90,9),(39,12),(51,7),(10,8)],(35,116,193,230))
    face([(-25,0),(32,-4),(38,-8),(65,-7),(94,-12),(124,-6),(148,-7),(188,0),
          (134,3),(97,8),(54,6),(30,9),(44,4)],(123,221,255,255))
    face([(0,0),(61,-3),(54,-1),(100,-7),(128,-3),(146,-5),(188,0),
          (141,2),(98,4),(72,2),(34,5)],(246,253,255,255))
    face([(63,5),(110,1),(94,4),(122,3),(90,9),(58,9)],(164,235,255,255))
    face([(31,-5),(75,-15),(56,-8),(85,-10),(63,-5)],(54,183,255,240))
    face([(83,-10),(97,-15),(129,-9),(113,-9)],(211,248,255,255))
    face([(116,6),(188,0),(150,5),(136,7)],(227,252,255,250))
    # Slender released ice splinters add negative space around the main silhouette.
    for x,y,ln,dy in [(-19,-12,43,5),(21,-17,38,5),(48,-22,44,8),(86,-19,24,3),
                       (7,15,28,-3),(42,22,42,-8),(94,15,28,-5)]:
        face([(x,y),(x+ln*.32,y+dy*.15-1.6),(x+ln,y+dy),(x+ln*.28,y+dy*.16+2.3)],(52,179,245,221))
        face([(x,y),(x+ln*.34,y+dy*.12-.5),(x+ln,y+dy),(x+ln*.3,y+dy*.2+.6)],(190,243,255,254))
    if k==7: im.putalpha(im.getchannel("A").point(lambda a:round(a*.42)))
    return bloom(im,2.8,.50).resize((W,H),PNG)

def wind(k,tx,ty):
    im=canvas()
    t=[.10,.28,.52,.73,.91,1,.94,.31][k]
    reach=[53,131,220,315,405,460,478,391][k]
    phase=k*.64
    for strand in range(5):
        j=strand
        dx=j*4
        base=ty+10+j*1.2
        pts=[(tx-reach-25+dx,base+5*math.sin(phase+j)),
             (tx-reach*.70,base+(48+j*2)*t+8*math.sin(phase)),
             (tx-reach*.39,base-85*t+4*math.cos(phase+j)),
             (tx+28*t-j*3,ty+3*j*t)]
        color=(26+8*j,105+12*j,185+11*j,round((88+13*j)*t))
        curve(im,pts,(7.2 if j==1 else 1.1+j*.36)*t,color)
    for j in range(3):
        dy=math.sin(phase+j)*5
        pts=[(tx-reach*.92+j*7,ty-16*t),(tx-reach*.61,ty-(71+dy+j*5)*t),
             (tx-reach*.25,ty+(56+j*5)*t),(tx+(25+j*5)*t,ty+dy*t)]
        curve(im,pts,(1.9 if j==0 else .7)*t,(119,217,255,round((107-j*11)*t)))
    return bloom(im,1.8,.3).resize((W,H),PNG)

def ground(k,tx,ty):
    im=canvas()
    strength=[.08,.22,.43,.68,.87,1,.95,.27][k]
    rng=random.Random(756)
    for i in range(21):
        x=352-rng.uniform(2,95)*strength
        y=350+rng.uniform(-1.5,2.2)
        tail=rng.uniform(40,248)*strength
        lift=rng.uniform(3,24)*strength
        rock=math.sin(k*.79+i)*2
        ctrl=[(x-tail,y+rock),(x-tail*.57,y-lift*2),(x-tail*.5,y+lift*.38),(x+rng.uniform(9,65),y+rock)]
        curve(im,ctrl,rng.uniform(1.1,4)*strength,(110+i*3,178+i*2,219+i,round((44+rng.random()*42)*strength)))
    return bloom(im,2.5,.5).resize((W,H),PNG)

def impact():
    width,height=320,280
    atlas=Image.new('RGBA',(width*4,height*2))
    rng=random.Random(723)
    rays=[]
    for j in range(36):
        angle=math.tau*(j+rng.uniform(-.37,.37))/36
        length=rng.uniform(37,90) if j%3 else rng.uniform(93,121)
        rays.append((math.cos(angle),math.sin(angle),length,rng.uniform(3,7) if j%3==0 else rng.uniform(1,3)))
    for k,(expand,energy,core) in enumerate([
            (.63,1,18),(1,1,24),(1.08,1,21),(1.13,.92,16),
            (1.16,.68,10),(1.19,.42,5),(1.21,.23,2),(1.22,.08,0)]):
        im=Image.new('RGBA',(width*S,height*S))
        for j,(dx,dy,length,thick) in enumerate(rays):
            root=(k*.085*length if j%3 else k*.04*length)
            length=expand*length
            def point(r,n):
                return (160+dx*r-dy*n,140+dy*r+dx*n)
            shoulder=min(length*.67,root+10+length*.16)
            edge=point(length,0)
            lhs=point(shoulder,thick*expand)
            ridge=point(shoulder+8,thick*.1)
            rhs=point(shoulder+4,-thick*.9)
            col=tuple([34,134,223,round(240*energy)])
            poly(im,[point(root,0),lhs,edge,rhs],col)
            poly(im,[point(root,0),lhs,edge,ridge],(157,227,255,round(254*energy)))
            if j%3==0:
                poly(im,[point(root,0),point(shoulder,thick*.50),edge,ridge],(237,251,255,round(255*energy)))
            if k>0 and j%4==1:
                r=length+3*k+2
                poly(im,[point(r,1),point(r+6,2.6),point(r+14+k,0),point(r+6,-1.8)],(149,233,255,round(242*energy)))
        if core:
            for j in range(2):
                reach=(core+10)*expand
                xy=[(160+math.cos(t*math.tau/22)*reach*(1 if t%2==0 else .50),
                     140+math.sin(t*math.tau/22)*reach*(1 if t%2==0 else .50)) for t in range(22)]
                poly(im,xy,((140,229,255,round(253*energy)),(245,252,255,round(255*energy)))[j])
                core*=.72
        im=bloom(im,3.2,.75).resize((width,height),PNG)
        atlas.paste(im,(k%4*width,k//4*height))
    return atlas


def main():
    impact().save(DEST/'impact-hit.png')
    track=next(s for s in (GAME/'spear-tips.lua').read_text(encoding='utf8').splitlines() if '["lunge"]' in s)
    tips=[tuple(map(float,s.split(','))) for s in re.findall(r'\{([-\d.,]+)\}',track)]
    for name,draw in [('lance',spear),('wind',wind),('ground',ground)]:
        atlas=Image.new('RGBA',(W*4,H*2))
        for k,(x,y,_) in enumerate(tips):
            atlas.paste(draw(k,400+2*x,352-2*y),(k%4*W,k//4*H))
        atlas.save(DEST/(name+'.png'))

if __name__=='__main__':
    main()
