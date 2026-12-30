"""Region 1's monsters, redrawn (step 319; design sheet docs/art/concepts/region1_monsters.md).

Same contract as build_creatures.py (joints of rig.json, Godot coordinates in the joint's space), plus a
painted hide: every builder ends with c.paint_hide, whose vertex colour multiplies the slot colours and
surfaces in ModelLibrary.HIDES. Build: tools/sh/rebuild_models.sh <sheet_dir> <id ...>.
"""
import math

import numpy as np

from kit import Shape, Sculpt, _rot, ball, blob, cyl, fur, limb, rbox, ribbon, tip, torus  # noqa: F401

# {slot: (tint of its dark patches, noise frequency x y z)}: low y = streaks down the body (fur, cloth).
FUR, CLOTH, SHELL = (26, 7, 16), (22, 4, 22), (9, 9, 9)
BONE = ((.5, .42, .3), (14, 8, 14))
TONES = {
    "gristlehop": {"main": ((.3, .3, .22), FUR), "belly": ((.62, .56, .46), FUR), "dark": ((.4, .38, .3), FUR), "claw": BONE},
    "rustcarapace": {"main": ((.26, .2, .18), SHELL), "belly": ((.5, .45, .4), SHELL), "dark": ((.4, .4, .4), SHELL),
                     "accent": ((.38, .34, .3), (12, 12, 12)), "claw": BONE},
    "mirebulb": {"main": ((.24, .34, .34), (8, 4, 8)), "belly": ((.5, .62, .55), SHELL), "dark": ((.4, .38, .34), (18, 6, 18)),
                 "accent": ((.45, .3, .4), SHELL), "claw": BONE},
    "hexlantern": {"main": ((.3, .28, .36), CLOTH), "dark": ((.4, .38, .42), CLOTH), "metal": ((.35, .28, .22), (16, 16, 16)), "claw": BONE},
}


def side(c,j): return 1. if c.joint[j]["xform"][0]>=0 else -1.
def chain(s,pts,rs,slot=None,k=.03):
    for i in range(len(pts)-1): s.add(limb(pts[i],pts[i+1],rs[i],rs[i+1]),slot,k=k if i else .03)

def gristlehop(c):
    """A starved marsh-hare gone feral: hunched over its own ribs, split lips, bone growing out of its spine."""
    c.detail = 1.9
    for i in range(2):
        s=side(c,f"Leg{i}"); g=Sculpt("main")
        g.add(blob((.02*s,.0,.08),(.12,.24,.25),(-25,0,0)))                 # haunch
        g.add(limb((.03*s,-.06,-.1),(.04*s,-.2,-.19),.105,.06),k=.06)       # knee forward
        g.bone=f"Shin{i}"
        g.add(limb((.04*s,-.2,-.17),(.045*s,-.27,.16),.06,.034),k=.03)      # shin back to the hock
        g.bone=f"Foot{i}"
        g.add(ball((.045*s,-.275,.18),.046),k=.02)
        g.add(limb((.045*s,-.28,.17),(.05*s,-.385,-.13),.036,.044),k=.02)   # long metatarsus
        for k in range(3):
            x=.05*s+(k-1)*.052
            g.add(limb((.05*s,-.375,-.12),(x*1.1,-.395,-.28),.035,.028),k=.02)
            g.add(tip((x*1.1,-.385,-.29),(x*1.25,-.42,-.41),.024),"claw",k=.006)
        g.bone=None
        for k in range(4): g.add(tip((.1*s,.1-.07*k,.2+.02*k),(.13*s,.02-.09*k,.4-.02*k),.045),k=.03)   # ragged breech fur
        g.paint(fur(blob((.05*s,-.35,.0),(.14,.1,.4)),.05,.03),"dark")
        c.sculpt(f"Leg{i}","leg",g,.006,1000,spikes=("main",)); c.bend(f"Leg{i}",g)
    b=Sculpt("main")
    b.add(blob((0,.0,.1),(.19,.2,.22)))                                     # pelvis
    b.add(limb((0,.08,.1),(0,.3,.02),.14,.15),k=.08)                        # starved waist
    b.add(blob((0,.33,-.06),(.215,.25,.22),(-28,0,0)),k=.07)                # deep ribcage
    b.add(blob((0,.47,.08),(.17,.13,.17)),k=.08)                            # hunch
    b.add(limb((0,.46,.0),(0,.55,-.12),.13,.1),k=.06)
    b.add(limb((.14,.38,-.12),(.19,.04,-.21),.1,.068),k=.05,sym=True)                          # shoulder
    M=_rot((-28,0,0))                                                        # ribs stand out of the hide
    for k in range(5):
        hh=.5-.26*k; w=math.sqrt(1-hh*hh)
        pts=[tuple(np.array((0,.33,-.06))+M@np.array((.215*w*math.sin(math.radians(q)),.25*(hh-.12*math.sin(math.radians(q))),-.22*w*math.cos(math.radians(q))))*1.015) for q in (28,55,82,110)]
        for s in (1.,-1.): chain(b,[(x*s,y,z) for x,y,z in pts],[.012,.018,.018,.01],k=.014)
    b.paint(fur(blob((0,.22,-.24),(.1,.26,.12)),.05,.03),"belly")
    for k in range(6):                                                      # mane tufts either side of the spine
        y=.6-.1*k; z=.1+.055*k
        b.add(tip((.05,y-.0,z-.03),(.12,y-.1,z+.17),.075),"dark",k=.035,sym=True); b.add(tip((.1,y-.05,z-.05),(.2,y-.15,z+.08),.05),"dark",k=.03,sym=True)
    for k in range(5):                                                      # spine bones, biggest on the hunch
        y=.6-.115*k; z=.08+.06*k; L=(.2,.27,.22,.16,.1)[k]
        b.add(tip((0,y,z),(0,y+L*.75,z+L*.85),.044-.004*k),"claw",k=.012)
    c.sculpt("Hips","body",b,.006,2800,spikes=("dark",))
    c.balls("Hips","core",[((0,.3,-.285),(.03,.05,.02),"glow")])
    h=Sculpt("main")
    h.add(blob((0,.07,.0),(.135,.13,.17)))                                  # narrow skull
    h.add(limb((0,.05,-.12),(0,-.02,-.36),.1,.062),k=.06)                   # long muzzle
    h.add(blob((.085,.0,-.08),(.055,.075,.11)),k=.04,sym=True)              # jaw muscle
    h.add(blob((.075,.135,-.13),(.065,.028,.085),(18,-10,24)),k=.02,sym=True)   # scowling brow
    h.add(limb((0,-.08,-.06),(0,-.135,-.31),.06,.035),k=.02)                # dropped jaw
    h.carve(blob((0,-.07,-.3),(.06,.028,.16),(-12,0,0)),k=.01,slot="dark")  # open mouth
    h.add(blob((0,.0,-.405),(.034,.024,.022)),"dark",k=.01)
    h.carve(limb((.03,.03,-.36),(.075,.02,-.2),.007),k=.012,sym=True)       # snarl crease
    h.add(tip((.019,-.05,-.385),(.014,-.17,-.4),.022),"claw",k=.004,sym=True)   # chisel incisors
    h.add(tip((.02,-.13,-.315),(.02,-.04,-.36),.015),"claw",k=.004,sym=True)
    for k in range(3): h.add(tip((.055,-.045,-.28+.05*k),(.055,-.095,-.28+.05*k),.011),"claw",k=.003,sym=True)
    er=Sculpt("main")
    for s in (1.,-1.):                                                      # long torn ears laid back
        pts=[(.075*s,.15,.04),(.14*s,.31,.13),(.19*s,.45,.26),(.2*s,.5,.42)]; w=[.035,.062,.055,.01]
        er.add(ribbon(pts,w,(0,math.sin(math.radians(35)),-math.cos(math.radians(35))),.02),k=.02)
        er.paint(blob((.155*s,.33,.1),(.034,.24,.03),(52,0,-16*s)),"belly")
        er.carve(ball((.245*s,.41,.24),.032),k=.006); er.carve(ball((.2*s,.27,.1),.02),k=.006)
        for k in range(3): h.add(tip((.1*s,.02-.04*k,.02),(.17*s,-.03-.05*k,.16),.04),k=.02)        # cheek ruff
    c.sculpt("Head","ears",er,.005,1100,max_cell=.008)
    h.paint(fur(blob((0,.06,-.2),(.16,.05,.12)),.04,.025),"dark")           # mask
    h.carve(ball((.088,.085,-.155),.036),k=.012,slot="dark",sym=True)
    c.sculpt("Head","head",h,.0045,3000)
    c.balls("Head","eyes",[((.085*s,.083,-.155),(.026,.021,.026),"eye") for s in (1,-1)]+[((.092*s,.083,-.18),(.006,.016,.006),"pupil") for s in (1,-1)])
    for i in range(2):
        s=side(c,f"Arm{i}"); a=Sculpt("main")
        a.add(limb((0,.06,.02),(.02*s,-.14,.06),.06,.042)); a.add(limb((.02*s,-.14,.06),(.0,-.36,-.07),.042,.028),k=.02)
        a.add(blob((0,-.4,-.1),(.042,.03,.055)),k=.02)
        a.add(tip((.03*s,-.14,.07),(.05*s,-.16,.17),.03),k=.02)
        for k in (-1,0,1): a.add(tip((.026*k,-.4,-.14),(.034*k,-.47,-.23),.015),"claw",k=.004)
        a.paint(fur(blob((0,-.36,-.08),(.1,.12,.12)),.04,.025),"dark")
        c.sculpt(f"Arm{i}","arm",a,.005,450); c.bend(f"Arm{i}", a, .015, {f"Arm{i}": ((0, .04, .02), (.02*s, -.13, .06)), f"Fore{i}": ((.02*s, -.16, .055), (0, -.33, -.055)), f"Paw{i}": ((0, -.4, -.1), (0, -.43, -.23))})
    t=Sculpt("main")
    for k in range(6): a=k*1.05; t.add(tip((0,0,.0),(math.sin(a)*.1,.04+math.cos(a)*.08,.2),.05),"belly" if k%2 else "main",k=.02)
    c.sculpt("Tail0","tail",t,.006,300,spikes=("main","belly"))
    c.paint_hide(TONES["gristlehop"])


def splay_bend(c, i, g, knee, foot):
    """The knee of a leg that goes out and down again (step 616, ModelLibrary.splay): each shape follows the half it lies nearest."""
    c.bend(f"Leg{i}", g, .02, {f"Leg{i}": ((0, 0, 0), knee), f"Shin{i}": (knee, foot)})


def rustcarapace(c):
    """A living siege ram: overlapping rusted plates over a furnace, a split ramming horn, crusher pincers."""
    c.detail = 1.7
    for i in range(4):
        j=f"Leg{i}"; s=side(c,j); z=1 if c.joint[j]["xform"][2]>0 else -1; g=Sculpt("dark")
        g.add(limb((0,.02,0),(.27*s,.1,.07*z),.1,.085)); g.add(limb((.27*s,.1,.07*z),(.4*s,-.2,.13*z),.085,.05),k=.02)
        g.add(tip((.4*s,-.2,.13*z),(.4*s,-.46,.16*z),.058),"claw",k=.01)
        g.add(blob((.29*s,.14,.08*z),(.125,.07,.12),(0,0,-25*s)),"main",k=.012)
        g.add(blob((.4*s,-.04,.12*z),(.07,.14,.09),(0,0,20*s)),"main",k=.012)
        g.add(tip((.34*s,.17,.09*z),(.47*s,.29,.14*z),.04),"accent",k=.01)
        c.sculpt(j,"leg",g,.007,550,spikes=("accent",)); splay_bend(c,i,g,(.27*s,.1,.07*z),(.4*s,-.46,.16*z))
    b=Sculpt("dark")
    b.add(blob((0,.12,.05),(.5,.24,.66)))
    for k in range(5):                                                       # overlapping back plates
        z=-.5+.27*k; w=(.56,.7,.75,.66,.46)[k]; h=(.42,.53,.55,.46,.3)[k]
        q=Sculpt("main"); q.add(blob((0,.2,z-.06),(w*.86,h*.84,.2),(-16,0,0))); q.add(blob((0,.21,z+.1),(w,h,.075),(-16,0,0)),k=.13)
        lo,hi=q.bounds(); b.add(Shape(q.field,lo,hi),"main",k=.004)
        for s in (1.,-1.):
            for ang,r in ((22,.06),(52,.055)):                                   # keels
                x,y=math.sin(math.radians(ang)),math.cos(math.radians(ang))
                b.add(tip((x*w*.84*s,.2+y*h*.86,z-.16),(x*w*1.07*s,.2+y*h*1.07+.05,z+.21),r),"accent",k=.03)
            b.carve(ball((.37*w*s*(1+.5*(k%2)),.21+h*(.95-.2*(k%2)),z+.2),.05),k=.01)        # chips
            b.add(tip((w*.86*s,.16,z),((w+.17)*s,.06,z+.22),.07),"accent",k=.03)
        b.add(tip((0,.2+h*.9,z-.14),(0,.26+h*1.06,z+.22),.06),"accent",k=.03)
    for k in range(4):                                                        # furnace light in the gaps
        z=-.365+.27*k; w=(.6,.7,.69,.54)[k]; h=(.45,.52,.49,.36)[k]
        b.add(blob((0,.2,z+.03),(w*.885,h*.875,.04),(-16,0,0)),"glow",k=.002)
    for (x,y,z) in ((.4,.6,-.1),(-.46,.5,.2),(.2,.72,.3),(-.25,.7,-.3)): b.carve(limb((x,y,z),(x*1.15,y-.12,z+.16),.016),k=.01,slot="dark")
    for k in range(3): b.add(limb((.16,-.02-.02*k,-.5+.2*k),(-.16,-.02-.02*k,-.5+.2*k),.07),"dark",k=.02)
    c.sculpt("Hips","body",b,.008,4000,spikes=("accent",))
    h=Sculpt("dark")
    h.add(blob((0,-.02,-.05),(.28,.2,.25)))
    h.add(blob((0,.1,-.06),(.36,.14,.27),(16,0,0)),"main",k=.012)                 # head shield
    h.add(blob((.2,.09,-.22),(.12,.05,.1),(14,-20,22)),"main",k=.02,sym=True)     # brow plates
    chain(h,[(0,.14,-.12),(0,.28,-.32),(0,.46,-.44)],[.13,.1,.075],"accent",.04)  # ram horn
    h.add(tip((.03,.44,-.43),(.2,.68,-.46),.075),"accent",k=.03,sym=True)          # forked
    h.add(tip((0,.33,-.36),(0,.36,-.56),.05),"accent",k=.03)
    for k in range(3): h.carve(torus((0,.2+.07*k,-.22-.065*k),.115-.012*k,.011,(50,0,0)),k=.008)
    h.add(tip((.12,-.12,-.2),(.03,-.22,-.42),.055),"claw",k=.01,sym=True)
    h.add(tip((.2,-.08,-.16),(.14,-.2,-.34),.04),"claw",k=.01,sym=True)
    h.carve(blob((0,-.1,-.27),(.09,.05,.08)),k=.01,slot="glow")
    h.carve(ball((.17,.03,-.255),.045),k=.01,slot="dark",sym=True)
    c.sculpt("Head","head",h,.006,2000)
    c.balls("Head","eyes",[((.17*s,.03,-.262),(.034,.022,.024),"eye") for s in (1,-1)]+[((.235*s,.0,-.2),(.018,.014,.016),"eye") for s in (1,-1)]+[((.172*s,.03,-.284),(.007,.018,.006),"pupil") for s in (1,-1)])
    for i in range(2):
        s=side(c,f"Arm{i}"); big=1.18 if s>0 else .92; a=Sculpt("dark")
        a.add(limb((0,0,0),(.12*s,-.1,-.2),.1,.085)); a.add(blob((.06*s,.04,-.09),(.13,.09,.16),(0,-25*s,-20*s)),"main",k=.012)
        p=np.array((.1*s,-.16,-.36)); a.add(blob(tuple(p),(.15*big,.13*big,.19*big)),"main",k=.03)
        a.add(limb(tuple(p+(.05*s,.02,-.12)),tuple(p+(.1*s*big,.03,-.32*big)),.085*big,.06*big),"main",k=.03)
        a.add(tip(tuple(p+(.1*s*big,.03,-.31*big)),tuple(p+(-.03*s,.03,-.5*big)),.062*big),"accent",k=.02)
        a.add(limb(tuple(p+(-.07*s,-.02,-.12)),tuple(p+(-.13*s*big,-.02,-.27*big)),.06*big,.045*big),"main",k=.02)
        a.add(tip(tuple(p+(-.13*s*big,-.02,-.26*big)),tuple(p+(-.02*s,-.0,-.44*big)),.046*big),"accent",k=.02)
        for k in range(3): a.add(tip(tuple(p+((.05+.015*k)*s*big,.02,(-.2-.07*k)*big)),tuple(p+((-.005+.015*k)*s*big,.02,(-.22-.07*k)*big)),.026),"claw",k=.005)
        for k in range(2): a.add(tip(tuple(p+(.1*s,.09,.02-.13*k)),tuple(p+(.17*s,.2,.06-.13*k)),.04),"accent",k=.01)
        c.sculpt(f"Arm{i}","pincer",a,.006,800,spikes=("accent",))
    c.paint_hide(TONES["rustcarapace"])


def mirebulb(c):
    """A carnivorous bog bulb: husk leaves peeled back from a ringed, glowing maw; it fishes with the bud."""
    c.detail = 1.95
    for i in range(4):
        j=f"Leg{i}"; s=side(c,j); z=1 if c.joint[j]["xform"][2]>0 else -1; g=Sculpt("dark")
        chain(g,[(-.04*s,.12,-.03*z),(.13*s,.1,.07*z),(.24*s,-.06,.13*z),(.22*s,-.22,.16*z)],[.09,.078,.058,.045])
        for k,(x,q) in enumerate(((.36,.14),(.25,.34),(.14,.22),(.33,.28))): g.add(tip((.22*s,-.2,.16*z),(x*s,-.32,q*z),.04),k=.025)
        g.add(tip((.2*s,.03,.1*z),(.33*s,.07,.17*z),.022),"claw",k=.01); g.add(limb((.0,.1,.0),(.17*s,-.04,.03*z),.03,.018),k=.015)
        g.carve(rbox((0,-.42,0),(.6,.1,.6),0.),k=.006); c.sculpt(j,"root",g,.006,480,spikes=("dark",))
    b=Sculpt("belly")
    b.add(blob((0,.38,.02),(.355,.37,.36)))
    b.add(limb((0,.6,.03),(0,.9,.02),.2,.075),"main",k=.12)
    for k in range(9):                                                         # overlapping husk leaves, peeled at the front
        a=math.radians(40+k*35); d=np.array((math.sin(a),0,-math.cos(a))); up=.36+.05*(k%2)
        b.add(blob(tuple(np.array((0,up,.02))+d*.245),(.165,.43,.14),(0,-math.degrees(a),0)),"main",k=.008)
        b.add(tip(tuple(np.array((0,up+.33,.02))+d*.25),tuple(np.array((0,up+.52,.02))+d*(.36+.04*(k%2))),.075),"main",k=.03)
        b.carve(limb(tuple(np.array((0,up-.3,.02))+d*.4),tuple(np.array((0,up+.26,.02))+d*.385),.009),k=.016)
    for s in (1.,-1.): b.add(blob((.25*s,.3,-.31),(.1,.3,.06),(0,-42*s,14*s)),"main",k=.012)  # split lips of husk
    b.carve(blob((0,.3,-.36),(.165,.2,.17)),k=.02,slot="dark")
    b.add(torus((0,.3,-.35),.17,.034,(90,0,0)),"accent",k=.015)
    for ring,(R,z,n,L) in enumerate(((.165,-.37,12,.1),(.125,-.3,9,.07))):       # rings of teeth
        for k in range(n):
            a=2*math.pi*k/n+.2*ring; o=np.array((math.sin(a)*R,.3+math.cos(a)*R*1.08,z))
            b.add(tip(tuple(o),tuple(o+(-math.sin(a)*L,-math.cos(a)*L,-.045+.03*ring)),.02),"claw",k=.004)
    for (x,y,z,r) in ((.2,.62,-.26,.05),(-.2,.62,-.26,.05),(.3,.52,-.21,.034),(-.3,.52,-.21,.034)): 
        b.add(ball((x,y,z+.015),r*1.35),"main",k=.02); b.carve(ball((x*1.04,y,z-.035),r),k=.008,slot="dark")
    for (x,y,z,r) in ((.31,.2,.28,.06),(-.2,.32,.4,.075),(.12,.14,.42,.05),(-.36,.16,.16,.05),(-.02,.5,.42,.045)): b.add(ball((x,y,z),r),"accent",k=.02)
    c.sculpt("Hips","body",b,.006,4200)
    c.balls("Hips","throat",[((0,.3,-.2),(.11,.14,.07),"glow")])
    c.balls("Hips","eyes",[((x*1.04,y,z-.03),(r*.72,)*3,"eye") for x,y,z,r in ((.2,.62,-.26,.05),(-.2,.62,-.26,.05),(.3,.52,-.21,.034),(-.3,.52,-.21,.034))])
    h=Sculpt("main")                                                            # the lure: a hooked stalk, hooded bud
    chain(h,[(0,-.18,.02),(0,.0,.07),(0,.14,.06),(0,.23,-.04),(0,.2,-.15)],[.07,.05,.042,.036,.03])
    for k in range(3): h.add(tip((0,-.1+.11*k,.09),(0,-.07+.12*k,.2),.026),"claw",k=.01)
    for k in range(6):
        a=2*math.pi*k/6; h.add(blob((math.sin(a)*.085,.12,-.17+math.cos(a)*.085),(.058,.13,.02),(-30,math.degrees(a),0)),"accent",k=.008)
    c.sculpt("Head","lure",h,.005,1300,max_cell=.011)
    g=Sculpt("glow"); g.add(blob((0,.07,-.17),(.06,.09,.06))); c.sculpt("Head","bud",g,.006,260)
    for i in range(2):
        s=side(c,f"Arm{i}"); a=Sculpt("main"); A=[(-.08,-.04,0),(.1,.1,-.04),(.28,.12,-.1),(.44,.02,-.16),(.53,-.13,-.2)]; w=[.05,.11,.13,.09,.02]
        for k in range(4):
            u=np.array(A[k+1])-np.array(A[k]); nn=np.array((-u[1]*s,u[0],0)); a.add(ribbon([(x*s,y,z) for x,y,z in A[k:k+2]],w[k:k+2],nn,.02),k=.03)
        for k in range(5):
            q=np.array((.1+.095*k,.1-.012*k*k,-.04-.033*k)); 
            for z in (1,-1): a.add(tip((q[0]*s,q[1],q[2]+z*.095*(1-.11*k)),((q[0]+.06)*s,q[1]-.02,q[2]+z*.17*(1-.11*k)),.022),"claw",k=.008)
        pts=[(x*s,y+.018,z) for x,y,z in A]; chain(a,pts,[.035,.026,.02,.014,.008],"dark",.01)
        c.sculpt(f"Arm{i}","leaf",a,.005,1000,max_cell=.008)
    c.paint_hide(TONES["mirebulb"])


def hexlantern(c):
    """A drowned lamplighter: iron ribs caging a hex-flame, an empty cowl, long bone hands, robe in wet ribbons."""
    c.bend_along("Hips", [("Hips", (0, -.12, 0)), ("Hem", (0, -.6, 0))])
    c.detail = 1.8
    r=Sculpt("main")
    for k in range(11):                                                          # torn ribbons instead of a cone
        a=2*math.pi*k/11; L=(.82,.6,.74,.52,.8,.64,.7,.56,.78,.6,.68)[k]; d=np.array((math.sin(a),0,math.cos(a)))
        P=[d*.22+(0,-.12,0),d*.2+(0,-.2-L*.28,.03),d*.21+(.05*math.sin(3*a),-.2-L*.62,.1),d*.27+(.07*math.cos(5*a),-.16-L*.92,.22)]
        r.add(ribbon(P,(.085,.075,.05,.012),d,.015),k=.018)
    r.add(torus((0,-.16,0),.235,.05),"dark",k=.03)
    c.sculpt("Hips","robe",r,.006,2400,max_cell=.01)
    m=Sculpt("metal")                                                             # ribcage lantern
    for s in (1.,-1.):
        for k in range(4):
            y=-.06+.1*k; R=(.19,.235,.25,.22)[k]; pts=[]
            for t in range(7): a=math.radians(180*t/6); pts.append((math.sin(a)*R*s,y-.05*math.sin(a/1.0),math.cos(a)*R))
            chain(m,pts,[.02,.02,.019,.018,.017,.015,.013],None,.008)
    m.add(limb((0,-.16,.22),(0,.36,.22),.03,.026),k=.01); m.add(limb((0,.0,-.23),(0,.26,-.24),.018),k=.008)
    for k in range(6): m.add(ball((0,-.12+.09*k,.245),.036),k=.012)
    m.add(torus((0,.34,0),.22,.03),k=.01); m.add(cyl((0,-.2,0),(0,-.14,0),.2,.015),k=.01)
    for s in (1.,-1.):                                                            # hanging chains
        c.balls("Hips","chain"+("R" if s>0 else "L"),[((.26*s,-.19-.052*k,-.06-.006*k),((.018,.032,.007),(.007,.032,.018))[k%2],"metal") for k in range(8)]+[((.26*s,-.64,-.11),(.03,.05,.03),"metal")],6)
    c.sculpt("Hips","cage",m,.004,2600,max_cell=.0075)
    f=Sculpt("glow"); f.add(blob((0,.0,0),(.11,.12,.11))); 
    for (x,z,h,q) in ((0,0,.32,.08),(.06,.03,.22,.05),(-.06,-.02,.25,.05)): f.add(tip((x,.03,z),(x*1.5,h,z+.02),q),k=.03)
    c.sculpt("Hips","flame",f,.007,600)
    h=Sculpt("main")                                                              # cowl
    h.add(limb((0,.06,.02),(0,.32,.05),.28,.2)); h.add(limb((0,.34,.06),(0,.5,.16),.17,.1),k=.06); h.add(limb((0,.5,.16),(0,.52,.34),.1,.05),k=.04); h.add(tip((0,.52,.34),(0,.42,.5),.052),k=.03)
    h.carve(blob((0,.19,-.24),(.16,.21,.25),(-14,0,0)),k=.015,slot="pupil")
    chain(h,[(-.17,.06,-.2),(-.15,.24,-.19),(0,.4,-.13),(.15,.24,-.19),(.17,.06,-.2)],[.03,.036,.034,.036,.03],k=.03)                         # overhanging peak
    h.carve(rbox((0,-.36,0),(.6,.3,.6),0.),k=.02)
    for k in range(12):                                                            # mantle in torn points
        a=2*math.pi*k/12+.26; d=np.array((math.sin(a),0,math.cos(a))); L=.2+.08*((k*5)%3)
        h.add(tip(tuple(d*.24+(0,.06,.02)),tuple(d*.4+(0,-L+.02,.02)),.095),k=.03)
    c.sculpt("Head","cowl",h,.006,2300)
    k_=Sculpt("claw"); k_.add(blob((0,.16,-.08),(.095,.115,.08))); k_.add(blob((0,.045,-.09),(.055,.06,.05)),k=.02)   # a skull deep in the dark
    k_.carve(ball((.042,.16,-.135),.034),k=.008,slot="pupil",sym=True); k_.carve(tip((0,.12,-.15),(0,.085,-.135),.016),k=.004,slot="pupil"); 
    c.sculpt("Head","skull",k_,.005,900)
    c.balls("Head","eyes",[((.042*s,.162,-.13),(.02,.015,.015),"eye") for s in (1,-1)])
    for i in range(2):
        s=side(c,f"Arm{i}"); a=Sculpt("main")
        a.add(limb((-.1*s,.05,0),(.05*s,-.14,.02),.075,.07)); a.add(limb((.05*s,-.14,.02),(.1*s,-.3,-.12),.07,.11),k=.03)
        for k in range(5): q=2*math.pi*k/5; a.add(tip((.1*s+math.sin(q)*.07,-.3,-.12+math.cos(q)*.07),(.12*s+math.sin(q)*.1,-.46-.07*(k%2),-.09+math.cos(q)*.11),.045),k=.02)
        a.carve(limb((.1*s,-.3,-.13),(.12*s,-.5,-.19),.075,.1),k=.01,slot="dark")
        hn=Sculpt("claw"); hn.add(limb((.09*s,-.2,-.06),(.1*s,-.4,-.19),.03,.024),"claw",k=.004); hn.add(blob((.1*s,-.43,-.21),(.042,.045,.025)),"claw",k=.012)
        for k in range(4):
            x=.1*s+(k-1.5)*.026; e=(x+(k-1.5)*.022,-.56,-.27); hn.add(limb((x,-.45,-.215),e,.013,.011),"claw",k=.004); hn.add(tip(e,(e[0],-.68,-.22),.012),"claw",k=.003)
        c.sculpt(f"Arm{i}","arm",a,.005,800); c.sculpt(f"Arm{i}","hand",hn,.004,600)
    c.paint_hide(TONES["hexlantern"])
