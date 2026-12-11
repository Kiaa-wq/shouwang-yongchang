-- All distances are world units unless specified. The original pellet is 4.5 units wide.
return {
    MuzzleFlash={width=181,height=142,duration=.097,brightness=1},
    ShockRing={width=91,height=136,duration=.145,speed=1.25,brightness=1},
    PressureWave={width=113,height=147,duration=.145,delay=.022,speed=1.05,brightness=.66},
    BulletVisual={size=1.8,brightness=1},
    FlameTrail={length=26,width=10,brightness=1,cycles=7.5,growTime=.095}, -- multiples of original pellet width
    FireWrap={width=37,height=39,brightness=.96,cycles=8},
    EmberParticles={count=16,impactCount=24,speed=215,duration=.235,size=1.2,brightness=1,
        flightInterval=.032,flightDuration=.13},
    GunSmoke={width=83,height=52,duration=.39,brightness=.78},
    HitExplosion={width=172,height=153,duration=.193,brightness=1},
    shake=.29,impactShake=.19
}
