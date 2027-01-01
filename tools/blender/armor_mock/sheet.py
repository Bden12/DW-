from PIL import Image, ImageDraw, ImageFont
D="/tmp/claude-0/s/958326328569/scratchpad/mock/out/"
S="/home/user/DW-/docs/art/armor_sleek_%s.png"
def font(n,b=True):
    return ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans%s.ttf"%("-Bold" if b else ""),n)
W=1080
import sys
PICK=sys.argv[1] if len(sys.argv)>1 else ""
NAMES={"a":("A","SLIPSTREAM","Aero shells and swept blades, like a fast jet"),
       "b":("B","ARENA","Bold rounded pads and a power pack, sci-fi sports armor"),
       "c":("C","CARAPACE","Smooth layered plates that hug the body")}
def load(n,w,h):
    im=Image.open(D+n+".png").convert("RGB")
    if n.startswith("pyrefang"):
        cw,ch=520,int(520*h/w)
        im=im.crop(((560-cw)//2,(620-ch)//2,(560+cw)//2,(620+ch)//2))
    return im.resize((w,h),Image.LANCZOS)
for v,(letter,name,line) in NAMES.items():
    rows=[("Low grade, front",0,"front"),("Low grade, behind",0,"back"),("Top grade, front",1,"front"),("Top grade, behind",1,"back"),("Top grade, as you see it in play",1,"game")]
    CW,CH=540,598
    H=170+60+len(rows)*(CH+46)+70+2*407+60
    im=Image.new("RGB",(W,H),(24,28,34)); d=ImageDraw.Draw(im)
    d.text((30,22),"LOOK %s: %s"%(letter,name),font=font(58),fill=(255,255,255))
    d.text((30,100),line,font=font(32,False),fill=(170,220,255))
    d.text((CW//2,190),"TODAY",font=font(40),fill=(170,170,170),anchor="mm")
    d.text((CW+CW//2,190),"NEW: "+name,font=font(40),fill=(115,217,255),anchor="mm")
    if v==PICK:
        d.rounded_rectangle((W-300,30,W-24,92),14,fill=(115,217,255))
        d.text((W-162,61),"MY PICK",font=font(34),fill=(10,20,30),anchor="mm")
    y=230
    for title,t,w in rows:
        d.text((W//2,y+22),title,font=font(28),fill=(235,235,235),anchor="mm"); y+=46
        im.paste(load("pyrefang_today_%d_%s"%(t,w),CW-4,CH),(0,y))
        im.paste(load("pyrefang_%s_%d_%s"%(v,t,w),CW-4,CH),(CW+4,y))
        y+=CH
    d.text((W//2,y+38),"The new look on the other four body shapes",font=font(30),fill=(235,235,235),anchor="mm"); y+=70
    forms=["cindrel","magmaul","flarelock","ashveil"]
    for i,f in enumerate(forms):
        im.paste(load("%s_%s_1_front"%(f,v),536,332*1),( (i%2)*544, y+(i//2)*407)) if False else None
        tile=load("%s_%s_1_front"%(f,v),364,403)
        bg=Image.new("RGB",(536,403),tile.getpixel((2,2))); bg.paste(tile,(86,0))
        im.paste(bg,((i%2)*544,y+(i//2)*407))
    y+=2*407+10
    d.text((W//2,y+6),"Rough models. Colours and detail get finished after you pick.",font=font(24,False),fill=(160,160,160),anchor="ma")
    im.crop((0,0,W,y+50)).save(S%letter.lower())
