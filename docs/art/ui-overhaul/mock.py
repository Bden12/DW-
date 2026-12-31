"""UI direction mockups (not the game). python3 mock.py [only-substring] [text scale]"""
import json, os, sys, random
from PIL import Image, ImageFilter, ImageDraw

S = os.path.dirname(os.path.abspath(__file__))
W = S + "/art/w/"
OUT = S + "/mock/"
os.makedirs(OUT + "a", exist_ok=True)
CARDS = json.load(open(W + "cards.json"))

# ---- art: trim to the drawing, square
for f in os.listdir(W):
    if f.endswith(".png"):
        im = Image.open(W + f).convert("RGBA")
        b = im.getchannel("A").point(lambda v: 255 if v > 8 else 0).getbbox()
        im = im.crop(b)
        if f != "hero.png":
            n = int(max(im.size) * 1.04)
            sq = Image.new("RGBA", (n, n))
            sq.paste(im, ((n - im.width) // 2, (n - im.height) // 2))
            im = sq
        im.save(OUT + "a/" + f)
bg = Image.open(S + "/art/camp.png").convert("RGB")
bg.filter(ImageFilter.GaussianBlur(9)).save(OUT + "a/blur.jpg", quality=92)
bg.filter(ImageFilter.GaussianBlur(3)).save(OUT + "a/soft.jpg", quality=92)

RAR = ["#e9ebee", "#5999ff", "#b25cff", "#ff9b30", "#ff4038"]
LARGE = False
RN = ["Common", "Rare", "Epic", "Legendary", "Mythic"]
GN = ["Alpha", "Beta", "Gamma", "Delta", "Epsilon", "Zeta", "Omega"]
GL = "αβγδεζΩ"
FAM = ["Longblade", "Greatblade", "Twinblades", "Rapier", "Spear", "Lance", "Thin Axe", "Honed Axe",
       "Double-Head Axe", "Warhammer", "Mace", "Flail", "Gauntlets", "Talons", "Breakers", "Handcannon",
       "Rifle", "Scattergun", "Launcher", "Staff", "Wand", "Lobber", "Burner"]


def art(f):
    return "a/%s.png" % f.lower().replace("-", "_").replace(" ", "_")


def emblem(kind, col="#dfe8f2"):
    """Armor / relic / chip art: drawn emblems (the game has no models for these)."""
    g = "<defs><linearGradient id='m' x1='0' y1='0' x2='1' y2='1'><stop offset='0' stop-color='#f4f8ff'/><stop offset='.5' stop-color='%s'/><stop offset='1' stop-color='#33465c'/></linearGradient></defs>" % col
    if kind == "core":
        p = "<path d='M50 6 L86 20 L80 66 L50 95 L20 66 L14 20Z' fill='url(#m)' stroke='#0b111c' stroke-width='3'/><path d='M50 18 L73 28 L69 61 L50 80 L31 61 L27 28Z' fill='#1a2a40'/><path d='M50 30 L62 48 L50 66 L38 48Z' fill='#7ee0ff'/>"
    elif kind == "board":
        p = "<rect x='14' y='22' width='72' height='56' rx='10' fill='url(#m)' stroke='#0b111c' stroke-width='3' transform='rotate(-20 50 50)'/><g transform='rotate(-20 50 50)' stroke='#7ee0ff' stroke-width='4' fill='none'><path d='M26 38h20l8 12h22'/><path d='M26 62h32l8-8h10'/></g>"
    else:
        p = "<circle cx='50' cy='50' r='34' fill='none' stroke='url(#m)' stroke-width='11'/><path d='M50 24 L64 50 L50 76 L36 50Z' fill='#ffd36b' stroke='#0b111c' stroke-width='3'/>"
    return "<svg viewBox='0 0 100 100' class='emb'>%s%s</svg>" % (g, p)


def bag_items():
    r = random.Random(7)
    out = []
    for i in range(60):
        rar = 4 if i < 2 else 3 if i < 6 else 2 if i < 15 else 1 if i < 30 else 0
        kind = "core" if i % 9 == 4 else "board" if i % 11 == 7 else "w"
        fam = FAM[(i * 5) % len(FAM)]
        gr = max(0, min(6, rar + r.randint(-1, 2)))
        out.append(dict(rar=rar, gr=gr, kind=kind, fam=fam,
                        name={"core": "Bark Plate", "board": "Scout Board", "w": fam}[kind], new=i in (1, 7, 16),
                        eq=i == 33, lock=i in (0, 3)))
    out[0].update(kind="w", fam="Longblade", name="Oathblade", gr=6)
    return out


ITEMS = bag_items()


def pic(it, cls="pic"):
    if it["kind"] == "w":
        f = "longblade_top" if it["name"] == "Oathblade" else it["fam"]
        return "<img class='%s' src='%s'>" % (cls, art(f))
    return "<div class='%s'>%s</div>" % (cls, emblem(it["kind"], RAR[it["rar"]]))


def pips(r):
    return "<span class='pips'>%s</span>" % ("<i></i>" * (r + 1))


def notches(g):
    return "<span class='notch'>%s</span>" % "".join("<b class='%s'></b>" % ("on" if i <= g else "") for i in range(7))


def grade(g):
    return "<span class='gr'><em>%s</em>%s%s</span>" % (GL[g], GN[g].upper(), notches(g))


def sec(card, title):
    for s in card["sections"]:
        if s["title"].startswith(title) and title:
            return s
    return None


def keys(*pairs):
    return "<div class='keys'>%s</div>" % "".join("<span><kbd>%s</kbd>%s</span>" % p for p in pairs)


def money():
    return "<div class='money'><span><i class='coin'></i>12 480</span><span><i class='shard'></i>318</span><span>BAG 60 / 60</span></div>"


BASE = """
@font-face{font-family:Raj;src:url('../fonts/Rajdhani-SemiBold.ttf');font-weight:600}
@font-face{font-family:Raj;src:url('../fonts/Rajdhani-Bold.ttf');font-weight:700}
@font-face{font-family:Raj;src:url('../fonts/Rajdhani-Medium.ttf');font-weight:500}
*{box-sizing:border-box;margin:0;padding:0}
body{width:1600px;height:900px;overflow:hidden;color:#eef2f8;font-family:Inter,sans-serif;position:relative;background:#070b12}
.bg{position:absolute;inset:0;width:1600px;height:900px;object-fit:cover}
.abs{position:absolute}
h1,h2,h3,.raj{font-family:Raj,sans-serif;font-weight:700;letter-spacing:.02em}
.cap{font-family:Raj;font-weight:700;letter-spacing:.2em;color:#73e6ff;font-size:calc(var(--s)*14px);text-transform:uppercase}
.dim{color:#adbccf}
.pips{display:inline-flex;gap:4px;vertical-align:middle}
.pips i{width:8px;height:8px;background:var(--r);transform:rotate(45deg);display:block}
.gr{display:inline-flex;align-items:center;gap:7px;font:700 calc(var(--s)*14px) Raj;letter-spacing:.14em}
.gr em{font-style:normal;font-size:calc(var(--s)*19px);border:1px solid var(--r);padding:0 7px;line-height:1.3;color:#fff}
.notch{display:inline-flex;gap:2px}.notch b{width:5px;height:12px;background:#ffffff22;transform:skewX(-18deg)}.notch b.on{background:var(--r)}
.emb{width:100%;height:100%;display:block;padding:8%}
.pic{object-fit:contain;display:block}
.money{position:absolute;right:44px;top:30px;display:flex;gap:28px;font:700 calc(var(--s)*21px) Raj;letter-spacing:.06em;align-items:center}
.money i{display:inline-block;width:14px;height:14px;margin-right:8px}
.coin{border-radius:50%;background:#ffd166}.shard{background:#73e6ff;transform:rotate(45deg) scale(.8)}
.keys{position:absolute;right:44px;bottom:18px;display:flex;gap:22px;font:600 calc(var(--s)*15px) Raj;letter-spacing:.06em;color:#c3cfdf;white-space:nowrap}
kbd{font:700 calc(var(--s)*13px) Raj;border:1px solid #7f93ab;border-radius:4px;padding:1px 8px;margin-right:8px;color:#fff;background:#0a1220}
.up{color:#72f08c}.down{color:#ff9b84}
.new{font:700 calc(var(--s)*11px) Raj;letter-spacing:.14em;background:#ffd166;color:#111;padding:0 5px;border-radius:2px}
.eq{font:700 calc(var(--s)*11px) Raj;letter-spacing:.14em;border:1px solid #73e6ff;color:#73e6ff;padding:0 5px;border-radius:2px}
"""


def page(name, css, body, scale):
    html = "<!doctype html><meta charset='utf-8'><style>:root{--s:%s}%s%s</style><body>%s</body>" % (scale, BASE, css, body)
    open(OUT + name + ".html", "w").write(html)


def blocks(card, fs_note=True):
    """Every block of a card below its header numbers, in the game's order."""
    out = []
    for s in card["sections"][1:]:
        t = s["title"]
        if t == "Masteries":
            rows = "".join("<div class='mast %s'><span>%s</span><em>%s</em></div>" % (
                "on" if m["on"] else "", ("◆ " if m["on"] else "◇ ") + m["name"],
                "ACTIVE" if m["on"] else m["state"].upper()) for m in s["lines"])
            out.append(("masteries", "<div class='blk'><div class='cap'>Masteries</div><div class='masts'>%s</div></div>" % rows))
        elif t == "":
            out.append(("roll", "<div class='blk roll'>%s</div>" % s["lines"][0]))
        elif t == "Ascended":
            out.append((t, "<div class='blk power asc'><div class='cap'>✦ Ascended · the Hungering</div><p>%s</p></div>" % s["lines"][1]))
        elif t.startswith("Chips"):
            rows = "".join("<div class='chip %s'><i></i>%s</div>" % ("empty" if "empty" in l else "", l) for l in s["lines"])
            out.append(("chips", "<div class='blk'><div class='cap'>%s</div>%s</div>" % (t, rows)))
        else:
            out.append((t, "<div class='blk %s'><div class='cap'>%s</div>%s</div>" % (
                "power" if t in ("Unique", "Perk") else "", t, "".join("<p>%s</p>" % l for l in s["lines"]))))
    return out


BLK = """
.blk{margin-top:14px}.blk p{font-size:calc(var(--s)*15px);line-height:1.45;margin-top:2px}
.roll{font-size:calc(var(--s)*13px);color:#93a3b8}
.asc{border-left:3px solid var(--r);padding:6px 0 6px 12px;background:linear-gradient(90deg,color-mix(in srgb,var(--r) 18%,transparent),transparent)}
.chip{font-size:calc(var(--s)*14px);display:flex;gap:9px;align-items:center;margin-top:5px;line-height:1.3}
.chip i{width:13px;height:13px;flex:none;background:#73e6ff;clip-path:polygon(25% 0,75% 0,100% 25%,100% 75%,75% 100%,25% 100%,0 75%,0 25%)}
.chip.empty{color:#8393a8}.chip.empty i{background:#ffffff25}
.masts{display:grid;grid-template-columns:1fr 1fr;gap:4px 14px;margin-top:4px}
.mast{display:flex;justify-content:space-between;font-size:calc(var(--s)*13.5px);color:#8e9db2;white-space:nowrap;gap:6px}
.mast.on{color:#fff}.mast em{font:700 calc(var(--s)*11px) Raj;letter-spacing:.1em;font-style:normal}
.mast.on em{color:#72f08c}
"""


def nums(card):
    lines = card["sections"][0]["lines"]
    atk = lines[0].split("ATK ")[1].split(" ")[0]
    return atk, lines


# =============================== A: SHOWCASE
A_CSS = BLK + """
.shade{position:absolute;inset:0;background:radial-gradient(ellipse 900px 700px at 46% 45%,#0b1628cc,#04070df7)}
.ring{position:absolute;border-radius:50%;border:2px solid var(--r);box-shadow:0 0 40px var(--r),inset 0 0 40px var(--r);opacity:.55}
.halo{position:absolute;border-radius:50%;background:radial-gradient(circle,color-mix(in srgb,var(--r) 38%,transparent),transparent 68%)}
.row{display:flex;align-items:center;gap:14px;height:62px;border-bottom:1px solid #ffffff14;padding:0 10px}
.row img,.row .th{width:52px;height:52px;flex:none}
.row b{font:700 calc(var(--s)*19px) Raj;color:var(--r);display:block;white-space:nowrap}
.row small{font:600 calc(var(--s)*13px) Raj;letter-spacing:.12em;color:#9fb0c6}
.row.sel{background:linear-gradient(90deg,#73e6ff33,transparent);border-left:4px solid #73e6ff}
.tab{font:700 calc(var(--s)*24px) Raj;letter-spacing:.18em;color:#8497b0;margin-right:38px}
.tab.on{color:#fff;border-bottom:3px solid #73e6ff;padding-bottom:6px}
.name{font:700 calc(var(--s)*34px)/1.05 Raj;color:var(--r)}
.big{font:700 calc(var(--s)*76px)/1 Raj}
"""


def a_card(card, rar, gr, img, x, y, w=760, h=860, cmpline=True):
    atk, lines = nums(card)
    bl = blocks(card)
    left = "".join(h for k, h in bl if k in ("Stats", "chips", "roll"))
    right = "".join(h for k, h in bl if k in ("Ascended", "Unique", "Perk", "Prime effects"))
    bottom = "".join(h for k, h in bl if k == "masteries")
    if not right:
        right = "<div class='blk dim'><p>No powers yet. Higher rarities add perks and more chip slots.</p></div>"
    title = card["name"].split(" · ")[0].replace("Mythic Prime ", "").replace("Common ", "")
    if card["name"].startswith("Mythic"):
        title = "Oathblade +10, the Hungering"
    more = "<div class='abs raj' style='left:0;right:0;bottom:0;height:60px;background:linear-gradient(transparent,#070c16 60%);color:#73e6ff;text-align:center;padding-top:30px;letter-spacing:.16em'>▼ MORE: SCROLL</div>" if LARGE and rar == 4 else ""
    ring = "".join("<div class='ring' style='left:%dpx;top:%dpx;width:%dpx;height:%dpx;border-width:%dpx'></div>" % (
        w / 2 - rw / 2, 196 - i * 9, rw, 46 + i * 14, 2) for i, rw in enumerate([300, 370, 440][: max(1, rar - 1)]))
    return f"""<div class='abs' style='left:{x}px;top:{y}px;width:{w}px;height:{h}px;--r:{RAR[rar]};background:linear-gradient(#0d1728e6,#070c16f2);border-top:4px solid var(--r);overflow:hidden'>
<div class='halo' style='left:{w/2-260}px;top:-130px;width:520px;height:520px;opacity:{0.25+rar*0.2}'></div>{ring}
<img src='{img}' class='abs' style='left:{w/2-132}px;top:-4px;width:264px;height:264px'>
<div class='abs' style='left:34px;top:20px'>{pips(rar)}<div class='cap' style='color:var(--r);margin-top:6px'>{RN[rar]}</div></div>
<div class='abs' style='right:34px;top:20px'>{grade(gr)}</div>
<div class='abs' style='left:34px;right:34px;top:248px'><div class='name'>{title}</div><div class='cap dim' style='color:#9fb0c6'>Longblade · Slash · your specialty</div>
<div style='display:flex;gap:30px;align-items:flex-end;margin-top:8px'><div class='big'>{atk}<span class='cap' style='margin-left:8px'>ATK</span></div>
<div style='font-size:calc(var(--s)*14px);line-height:1.5;padding-bottom:8px' class='dim'>{"<br>".join([lines[0].split(" · ")[1]] + lines[1:])}</div>
{("<div class='up raj' style='font-size:calc(var(--s)*28px);margin-left:auto;padding-bottom:12px'>▲ +918</div>") if cmpline and rar == 4 else ""}</div>
<div style='display:grid;grid-template-columns:1fr 1fr;gap:0 28px;border-top:1px solid #ffffff1f;margin-top:4px'><div>{left}</div><div>{right}</div></div>
<div style='margin-top:4px'>{bottom}</div></div>{more}</div>"""


def a_screens(scale):
    global LARGE
    LARGE = scale > 1
    top = CARDS["top"]
    page("a_cards", A_CSS, "<img class='bg' src='a/blur.jpg'><div class='shade'></div>"
         + a_card(CARDS["low"], 0, 0, art("longblade"), 28, 20) + a_card(top, 4, 6, art("longblade_top"), 812, 20), scale)
    rows = ""
    for i, it in enumerate(ITEMS[:11]):
        nm = it["name"]
        rows += "<div class='row %s' style='--r:%s'>%s<div><b>%s</b><small>%s %s · %s %s</small></div><div style='margin-left:auto;text-align:right'>%s</div></div>" % (
            "sel" if i == 0 else "", RAR[it["rar"]], pic(it, "th pic"), nm, pips(it["rar"]), "", GL[it["gr"]], GN[it["gr"]].upper(),
            "<span class='new'>NEW</span>" if it["new"] else "🔒" if it["lock"] else "")
    bl = blocks(top)
    right = "".join(h for k, h in bl if k in ("Ascended", "Unique", "Perk", "chips"))
    page("a_bag", A_CSS, f"""<img class='bg' src='a/blur.jpg'><div class='shade'></div>
<div class='abs' style='left:44px;top:28px'><span class='tab'>GEAR</span><span class='tab on'>BAG</span><span class='tab'>SPELLS</span><span class='tab'>BUILD</span></div>{money()}
<div class='abs cap' style='left:44px;top:100px'>Sorted by rarity · 1–11 of 60</div>
<div class='abs' style='left:34px;top:126px;width:400px'>{rows}</div>
<div class='abs' style='left:440px;top:140px;width:4px;height:680px;background:#ffffff14'><div style='height:125px;background:#73e6ff'></div></div>
<div style='--r:{RAR[4]}'>
<div class='halo' style='left:470px;top:60px;width:700px;height:700px'></div>
<div class='ring' style='left:590px;top:640px;width:460px;height:100px'></div><div class='ring' style='left:540px;top:626px;width:560px;height:130px'></div>
<img class='abs' src='{art("longblade_top")}' style='left:520px;top:100px;width:600px;height:600px'>
<div class='abs' style='left:480px;width:680px;top:750px;text-align:center'>{pips(4)} <span class='cap' style='color:var(--r);margin:0 14px'>Mythic</span> {grade(6)}<div class='name'>Oathblade +10, the Hungering</div></div>
<div class='abs' style='left:1180px;top:96px;width:380px;height:740px;overflow:hidden;-webkit-mask-image:linear-gradient(#000 93%,transparent)'>
<div class='big'>936<span class='cap' style='margin-left:8px'>ATK</span> <span class='up' style='font-size:calc(var(--s)*28px)'>▲ +918</span></div>
<div class='dim' style='font-size:calc(var(--s)*14px);line-height:1.5'>Crit 8% ×1.6 · applies Bleed<br><span class='up'>▲ +13% crit</span> · <span class='up'>▲ +3 chip slots</span></div>{right}</div></div>
{keys(("A","Equip"),("X","Lock"),("Y","Sort"),("R-STICK","More ▼"),("B","Back"))}""", scale)
    fod = ""
    for i, it in enumerate(ITEMS[20:27]):
        fod += "<div class='abs' style='left:%dpx;top:676px;width:128px;height:150px;--r:%s;background:#0d1728ee;border-bottom:4px solid var(--r);%s'>%s<div style='text-align:center;font:700 calc(var(--s)*14px) Raj'>%s · %d pts</div>%s</div>" % (
            300 + i * 144, RAR[it["rar"]], "outline:3px solid #ffd166" if i < 4 else "", pic(it, "th pic").replace("class='th pic'", "style='width:100px;height:100px;margin:8px auto;display:block;object-fit:contain'"),
            GL[it["gr"]], [80, 80, 60, 40, 10, 10, 10][i], "<div class='abs' style='right:6px;top:4px;color:#ffd166;font:700 22px Raj'>✓</div>" if i < 4 else "")
    page("a_forge", A_CSS, f"""<img class='bg' src='a/blur.jpg'><div class='shade'></div>
<div class='abs' style='left:44px;top:28px'><span class='tab on'>FORGE · UPGRADE</span><span class='tab'>REROLL</span><span class='tab'>IMPRINT</span></div>{money()}
<div style='--r:{RAR[2]}'><div class='halo' style='left:450px;top:40px;width:700px;height:640px'></div>
<div class='ring' style='left:560px;top:530px;width:480px;height:110px'></div>
<img class='abs' src='{art("longblade_mid")}' style='left:560px;top:80px;width:480px;height:480px'>
<div class='abs' style='left:60px;top:190px;width:380px'><div class='cap'>Prime Longblade</div><div class='big'>+2 <span style='color:#73e6ff'>→ +3</span></div>
<div class='raj' style='font-size:calc(var(--s)*34px);margin-top:20px'>ATK 24 → 25 <span class='up'>▲ +1</span></div></div>
<div class='abs' style='left:1180px;top:190px;width:370px'><div class='cap'>Unlocks at +3 · pick one</div><div class='blk power asc'><p>Every 4th swing releases a slash wave</p></div><div class='blk power asc'><p>Finishers: +20% damage for 4 s</p></div>
<div class='blk'><div class='cap'>Cost</div><p>✓ 1 Spire Core</p><p class='down'>✕ 1 Blade Fragment (you have 0)</p></div></div>
<div class='abs' style='left:450px;width:700px;top:590px;text-align:center'><div class='raj' style='font-size:calc(var(--s)*20px);letter-spacing:.14em'>FODDER 375 / 580 POINTS</div>
<div style='height:16px;background:#ffffff18;margin-top:6px'><div style='height:16px;width:65%;background:repeating-linear-gradient(115deg,#ffd166 0 10px,#e0a93c 10px 14px)'></div></div></div></div>
{fod}{keys(("A","Add / remove"),("Y","Auto-pick cheapest"),("START","Upgrade"),("B","Back"))}""", scale)


# =============================== B: COLLECTOR CARDS
B_CSS = BLK + """
.veil{position:absolute;inset:0;background:#060a12e8}
.panel{position:absolute;background:linear-gradient(#101c30,#0a1220);border:1px solid #2b4563}
.tile{position:absolute;width:128px;height:128px;background:radial-gradient(circle at 50% 40%,color-mix(in srgb,var(--r) calc(var(--g)*1%),#16233a),#0b1322 75%);
 clip-path:polygon(12px 0,100% 0,100% calc(100% - 12px),calc(100% - 12px) 100%,0 100%,0 12px);border:1px solid #ffffff1c}
.tile .p{position:absolute;left:12px;top:8px;width:102px;height:102px}
.tile .foot{position:absolute;left:0;right:0;bottom:0;height:5px;background:var(--r)}
.tile .g{position:absolute;right:5px;bottom:9px;font:700 calc(var(--s)*19px) Raj;border:1px solid var(--r);padding:0 6px;background:#050912d0;line-height:1.25}
.tile .pp{position:absolute;left:8px;bottom:11px}.tile .pips i{width:6px;height:6px}
.tile .tl{position:absolute;left:7px;top:6px}
.sel{outline:3px solid #73e6ff;outline-offset:3px}
.head{font:700 calc(var(--s)*15px) Raj;letter-spacing:.2em;display:flex;align-items:center;gap:10px}
.head:after{content:'';height:1px;background:currentColor;opacity:.4;flex:1}
.card{position:absolute;overflow:hidden}
.card .in{position:absolute;inset:0;padding:0 26px 14px;overflow:hidden}
.plate{font:700 calc(var(--s)*28px)/1.05 Raj;text-align:center}
.stat{display:flex;justify-content:center;gap:12px;align-items:baseline}
.stat b{font:700 calc(var(--s)*56px)/1 Raj}
"""


def b_card(card, rar, gr, img, x, y, w=540, h=860, brief=False):
    atk, lines = nums(card)
    bl = blocks(card)
    body = "".join(h for k, h in bl)
    col = RAR[rar]
    # the frame gains structure with rarity; grade adds the crown of notches
    fr = "<polygon points='18,2 %d,2 %d,18 %d,%d %d,%d 18,%d 2,%d 2,18' fill='none' stroke='%s' stroke-width='%d'/>" % (
        w - 18, w - 2, w - 2, h - 18, w - 18, h - 2, h - 2, h - 18, col, 2 + rar)
    if rar >= 2:
        fr += "<polygon points='26,10 %d,10 %d,26 %d,%d %d,%d 26,%d 10,%d 10,26' fill='none' stroke='%s' stroke-width='1' opacity='.7'/>" % (
            w - 26, w - 10, w - 10, h - 26, w - 26, h - 10, h - 10, h - 26, col)
    if rar >= 4:
        for cx, cy, dx, dy in [(4, 4, 1, 1), (w - 4, 4, -1, 1), (4, h - 4, 1, -1), (w - 4, h - 4, -1, -1)]:
            fr += "<path d='M%d %dl%d 0l%d %dl%d %dl0 %dz' fill='%s'/>" % (cx, cy, 70 * dx, -12 * dx, 9 * dy, -40 * dx, 9 * dy, 52 * dy, col)
        fr += "<path d='M%d 0l80 0l-22 22l-18 -10l-18 10z' fill='%s'/>" % (w / 2 - 40, col)
    more = "<div class='abs raj' style='left:14px;right:14px;bottom:14px;height:56px;background:linear-gradient(transparent,#080e19 55%);color:#73e6ff;text-align:center;padding-top:30px;letter-spacing:.16em;font-size:15px'>▼ CHIPS AND MASTERIES</div>" if rar == 4 else ""
    title = "Oathblade +10<br><span style='font-size:.68em'>the Hungering</span>" if rar == 4 else "Longblade"
    return f"""<div class='card' style='left:{x}px;top:{y}px;width:{w}px;height:{h}px;--r:{col};background:linear-gradient(color-mix(in srgb,{col} {6+rar*4}%,#111d31),#080e19 45%)'>
<div class='in'><div style='height:236px;position:relative;margin:0 -26px;background:radial-gradient(ellipse at 50% 55%,color-mix(in srgb,{col} {14+rar*9}%,transparent),transparent 65%)'>
<img src='{img}' style='position:absolute;left:{w/2-118}px;top:8px;width:236px;height:236px'>
<div class='abs' style='left:34px;top:30px'>{pips(rar)}<div class='cap' style='color:var(--r)'>{RN[rar]}</div></div>
<div class='abs' style='right:30px;top:30px;text-align:right'><div class='raj' style='font-size:calc(var(--s)*40px);line-height:1;border:2px solid var(--r);padding:0 10px;display:inline-block'>{GL[gr]}</div><br>{notches(gr)}<div class='cap' style='color:#fff'>{GN[gr]}</div></div></div>
<div class='plate' style='color:var(--r);border-top:1px solid var(--r);border-bottom:1px solid var(--r);padding:6px 0;margin-top:4px'>{title}</div>
<div class='stat' style='margin-top:8px'><b>{atk}</b><span class='cap'>ATK</span>{"<span class='up raj' style='font-size:calc(var(--s)*24px)'>▲ +918</span>" if rar == 4 else "<span class='eq'>EQUIPPED</span>"}</div>
<div class='dim' style='text-align:center;font-size:calc(var(--s)*13.5px)'>{" · ".join([lines[0].split(" · ")[1], lines[1].split(",")[0], "Slash " + lines[3].split()[-1]])}</div>{body}</div>{more}
<svg class='abs' style='left:0;top:0;pointer-events:none' width='{w}' height='{h}'>{fr}</svg></div>"""


def b_tile(it, x, y, sel=False):
    return "<div class='abs %s' style='left:%dpx;top:%dpx;width:128px;height:128px'><div class='tile' style='--r:%s;--g:%d;left:0;top:0'>%s<span class='pp'>%s</span><span class='g'>%s</span><div class='foot'></div><span class='tl'>%s</span></div></div>" % (
        "sel" if sel else "", x, y, RAR[it["rar"]], 8 + it["rar"] * 9, pic(it, "p pic"), pips(it["rar"]), GL[it["gr"]],
        "<span class='new'>NEW</span>" if it["new"] else "<span class='eq'>ON</span>" if it["eq"] else "🔒" if it["lock"] else "")


def b_screens(scale):
    page("b_cards", B_CSS, "<img class='bg' src='a/blur.jpg'><div class='veil'></div>"
         + b_card(CARDS["low"], 0, 0, art("longblade"), 210, 20) + b_card(CARDS["top"], 4, 6, art("longblade_top"), 850, 20), scale)
    grid, x0, y = "", 46, 150
    i = 0
    for rar, count in [(4, 2), (3, 4), (2, 9), (1, 14)]:
        if y > 760:
            break
        grid += "<div class='abs head' style='left:%dpx;top:%dpx;width:962px;color:%s'>%s %s · %d</div>" % (x0, y, RAR[rar], pips(rar).replace("class='pips'", "class='pips' style='--r:%s'" % RAR[rar]), RN[rar].upper(), count)
        y += 26
        chunk = [t for t in ITEMS if t["rar"] == rar]
        for j, it in enumerate(chunk):
            yy = y + (j // 7) * 138
            if yy > 720:
                break
            grid += b_tile(it, x0 + (j % 7) * 138, yy, rar == 4 and j == 0)
        y += ((len(chunk) - 1) // 7 + 1) * 138 + 4
    tabs = "".join("<span class='raj' style='font-size:calc(var(--s)*19px);letter-spacing:.14em;padding:5px 18px;margin-right:6px;border:1px solid #2b4563;%s'>%s</span>" % ("background:#73e6ff;color:#06101c" if k == 0 else "color:#9fb0c6", t) for k, t in enumerate(["ALL 60", "WEAPONS 48", "CORES 7", "BOARDS 5"]))
    page("b_bag", B_CSS, f"""<img class='bg' src='a/blur.jpg'><div class='veil'></div>
<div class='abs'><h1 class='abs' style='left:46px;top:22px;font-size:calc(var(--s)*44px)'>Bag</h1></div>{money()}<div class='abs' style='left:46px;top:96px;white-space:nowrap'>{tabs}</div>
<div class='abs' style='left:0;top:0;width:1030px;height:858px;overflow:hidden'>{grid}</div>
<div class='abs' style='left:1016px;top:150px;width:5px;height:690px;background:#ffffff14'><div style='height:200px;background:#73e6ff'></div></div>
{b_card(CARDS["top"], 4, 6, art("longblade_top"), 1040, 82, 524, 768)}
{keys(("A","Equip"),("X","Lock"),("Y","Sort"),("LB RB","Category"),("R-STICK","Scroll card"),("B","Back"))}""", scale)
    fod = "".join(b_tile(it, 514 + (j % 4) * 144, 250 + (j // 4) * 144) + ("<div class='abs raj' style='left:%dpx;top:%dpx;width:136px;height:136px;border:4px solid #ffd166;text-align:right;color:#ffd166;font-size:26px;padding-right:8px'>✓ USE</div>" % (510 + (j % 4) * 144, 246 + (j // 4) * 144) if j < 6 else "") for j, it in enumerate(ITEMS[18:30]))
    page("b_forge", B_CSS, f"""<img class='bg' src='a/blur.jpg'><div class='veil'></div>
<h1 class='abs' style='left:46px;top:22px;font-size:calc(var(--s)*44px)'>Forge · Upgrade</h1>{money()}
<div class='panel' style='left:46px;top:110px;width:430px;height:730px;--r:{RAR[2]};border-top:4px solid var(--r);text-align:center;padding:20px'>
{pips(2)}<div class='cap' style='color:var(--r)'>Epic · Prime</div><img src='{art("longblade_mid")}' style='width:330px;height:330px'><div class='plate'>Prime Longblade +2</div>
<div style='margin:14px 0'>{grade(0)}</div><div class='stat'><b>24</b><span class='cap'>ATK now</span></div></div>
<div class='cap abs' style='left:514px;top:122px'>Pick fodder · 6 chosen</div>
<div class='abs' style='left:514px;top:154px;width:560px'><div class='raj' style='font-size:calc(var(--s)*24px)'>375 / 580 POINTS</div><div style='height:18px;background:#ffffff18;margin-top:6px'><div style='height:18px;width:65%;background:#ffd166'></div></div></div>{fod}
<div class='panel' style='left:1124px;top:110px;width:430px;height:730px;--r:{RAR[2]};border-top:4px solid #72f08c;padding:26px'>
<div class='cap'>After the upgrade</div><div class='plate' style='text-align:left;margin-top:8px'>Prime Longblade +3</div><div class='stat' style='justify-content:flex-start;margin-top:20px'><b>25</b><span class='cap'>ATK</span><span class='up raj' style='font-size:26px'>▲ +1</span></div>
<div class='blk'><div class='cap'>New power · pick one</div></div><div class='blk power asc'><p>Every 4th swing releases a slash wave</p></div><div class='blk power asc'><p>Finishers: +20% damage for 4 s</p></div>
<div class='blk'><div class='cap'>Cost</div><p>✓ 1 Spire Core</p><p class='down'>✕ 1 Blade Fragment (you have 0)</p></div>
<div class='abs raj' style='left:26px;right:26px;bottom:26px;height:60px;border:2px solid #62718a;color:#8796ad;font-size:calc(var(--s)*22px);text-align:center;line-height:56px;letter-spacing:.12em'>NEEDS 205 MORE POINTS</div></div>
{keys(("A","Add / remove"),("Y","Auto-pick cheapest"),("START","Upgrade"),("B","Back"))}""", scale)


# =============================== C: CHARACTER FIRST
C_CSS = BLK + """
.glass{position:absolute;background:#0a1526e8;border:1px solid #73e6ff55;border-radius:18px}
.slot{position:absolute;width:118px;height:118px;border-radius:50%;background:#0a1526ee;border:3px solid var(--r);text-align:center}
.slot .p{width:86px;height:86px;margin:13px auto;display:block}
.slot span{position:absolute;left:-30px;right:-30px;top:120px;font:700 calc(var(--s)*13px) Raj;letter-spacing:.14em;text-shadow:0 1px 4px #000}
.li{position:absolute;width:352px;height:70px;border-radius:12px;background:#111f36;display:flex;align-items:center;gap:10px;padding:0 10px;border-left:6px solid var(--r)}
.li .p{width:56px;height:56px;flex:none}
.li b{font:700 calc(var(--s)*17px) Raj;display:block;white-space:nowrap}.li small{font:600 calc(var(--s)*12px) Raj;letter-spacing:.1em;color:#adbccf}
.li.sel{outline:3px solid #73e6ff;background:#173353}
.pill{font:700 calc(var(--s)*16px) Raj;letter-spacing:.14em;border-radius:99px;padding:6px 18px;background:#0a1526e8;border:1px solid #73e6ff55;margin-right:8px}
.pill.on{background:#73e6ff;color:#06101c}
"""


def c_card(card, rar, gr, img, x, y, w=760, h=860):
    atk, lines = nums(card)
    bl = blocks(card)
    body = "".join(h for k, h in bl)
    title = "Oathblade +10, the Hungering" if rar == 4 else "Longblade"
    return f"""<div class='glass' style='left:{x}px;top:{y}px;width:{w}px;height:{h}px;--r:{RAR[rar]};overflow:hidden'>
<div style='height:{6+rar*4}px;background:repeating-linear-gradient(115deg,var(--r) 0 22px,color-mix(in srgb,var(--r) 45%,#000) 22px {22+rar*4}px)'></div>
<div class='abs' style='left:0;top:40px;width:250px;text-align:center'><div style='width:220px;height:220px;margin:0 auto;border-radius:50%;border:{2+rar*2}px {"double" if rar==4 else "solid"} var(--r);background:radial-gradient(circle,color-mix(in srgb,var(--r) {10+rar*10}%,#14243c),#081120)'><img src='{img}' style='width:100%;height:100%'></div>
<div style='margin-top:18px'>{pips(rar)}</div><div class='cap' style='color:var(--r)'>{RN[rar]}</div><div style='margin-top:14px'>{grade(gr)}</div>
<div class='raj' style='font-size:calc(var(--s)*72px);margin-top:26px;line-height:1'>{atk}</div><div class='cap'>ATK</div>{"<div class='up raj' style='font-size:calc(var(--s)*28px)'>▲ +918</div>" if rar==4 else "<div style='margin-top:8px'><span class='eq'>EQUIPPED</span></div>"}</div>
<div class='abs' style='left:262px;right:28px;top:34px'><div class='raj' style='font-size:calc(var(--s)*32px);line-height:1.05;color:var(--r)'>{title}</div><div class='cap' style='color:#adbccf'>Longblade · Slash</div>
<p class='dim' style='font-size:calc(var(--s)*14px);margin-top:6px;line-height:1.5'>{"<br>".join([lines[0].split(" · ")[1]] + lines[1:])}</p>{body}</div></div>"""


def c_slot(it, x, y, label, sel=False):
    return "<div class='slot %s' style='left:%dpx;top:%dpx;--r:%s'>%s<span>%s</span></div>" % ("sel" if sel else "", x, y, RAR[it["rar"]], pic(it, "p pic") if it["kind"] != "relic" else "<div class='p'>%s</div>" % emblem("relic"), label)


def c_screens(scale):
    page("c_cards", C_CSS, "<img class='bg' src='a/soft.jpg'><div class='abs' style='inset:0;background:#05090fcc'></div>"
         + c_card(CARDS["low"], 0, 0, art("longblade"), 28, 20) + c_card(CARDS["top"], 4, 6, art("longblade_top"), 812, 20), scale)
    lst = ""
    for i, it in enumerate(ITEMS[:16]):
        lst += "<div class='li %s' style='left:%dpx;top:%dpx;--r:%s'>%s<div><b>%s</b><small>%s %s %s</small></div><div style='margin-left:auto'>%s</div></div>" % (
            "sel" if i == 0 else "", 842 + (i % 2) * 362, 150 + (i // 2) * 78, RAR[it["rar"]], pic(it, "p pic"), it["name"], pips(it["rar"]), GL[it["gr"]], GN[it["gr"]].upper(),
            "<span class='new'>NEW</span>" if it["new"] else "🔒" if it["lock"] else "")
    w = dict(rar=0, gr=0, kind="w", fam="Longblade", name="Longblade")
    hero = "<div class='abs' style='left:170px;top:660px;width:400px;height:90px;border-radius:50%;border:3px solid #73e6ff;box-shadow:0 0 40px #73e6ff,inset 0 0 40px #73e6ff'></div><img class='abs' src='a/hero.png' style='left:180px;top:200px;height:520px;width:390px;object-fit:contain'>"
    slots = c_slot(w, 46, 200, "WEAPON", True) + c_slot(dict(rar=2, kind="core"), 46, 368, "CORE") + c_slot(dict(rar=1, kind="board"), 46, 536, "BOARD") + c_slot(dict(rar=3, kind="relic"), 640, 284, "RELIC 1") + c_slot(dict(rar=0, kind="relic"), 640, 452, "RELIC 2")
    page("c_bag", C_CSS, f"""<img class='bg' src='a/soft.jpg'><div class='abs' style='inset:0;background:linear-gradient(90deg,#05090f55,#05090fee 55%)'></div>
<h1 class='abs' style='left:46px;top:24px;font-size:calc(var(--s)*44px);text-shadow:0 2px 8px #000'>Cindrel <span class='cap'>Level 24 · Blades</span></h1>{money()}
{hero}<div class='abs' style='left:262px;top:128px'><span class='eq' style='background:#0a1526'>PREVIEWING: OATHBLADE</span></div>{slots}<div class='abs raj' style='left:60px;top:780px;font-size:calc(var(--s)*24px);word-spacing:8px;text-shadow:0 1px 6px #000'>ATK 18 &nbsp; HP 220 &nbsp; DEF 110 &nbsp; SPD 85 &nbsp; STR 85</div>
<div class='abs' style='left:842px;top:96px;white-space:nowrap'><span class='pill on'>ALL 60</span><span class='pill'>WEAPONS</span><span class='pill'>ARMOR</span><span class='pill'>RELICS</span></div>
{lst}<div class='abs' style='left:1570px;top:150px;width:5px;height:616px;background:#ffffff14'><div style='height:170px;background:#73e6ff'></div></div>
<div class='glass' style='left:842px;top:780px;width:714px;height:80px;--r:{RAR[4]};display:flex;align-items:center;gap:22px;padding:0 20px;border-color:var(--r)'>
<div class='raj up' style='font-size:calc(var(--s)*30px)'>▲ +918 ATK</div><div class='raj up' style='font-size:calc(var(--s)*22px)'>▲ +13% crit</div><div style='margin-left:auto;font:700 16px Raj'><kbd>Y</kbd>FULL CARD</div></div>
{keys(("A","Equip"),("X","Lock"),("Y","Card"),("LB RB","Category"),("B","Back"))}""", scale)
    page("c_forge", C_CSS, f"""<img class='bg' src='a/soft.jpg'><div class='abs' style='inset:0;background:linear-gradient(90deg,#05090f55,#05090fee 55%)'></div>
<h1 class='abs' style='left:46px;top:24px;font-size:calc(var(--s)*44px);text-shadow:0 2px 8px #000'>The Forge</h1>{money()}{hero}
<div class='glass' style='left:760px;top:110px;width:796px;height:730px;padding:30px'><div class='cap'>Upgrade</div><div class='raj' style='font-size:calc(var(--s)*36px)'>Prime Longblade +2 → +3 &nbsp;<span class='up'>▲ +1 ATK</span></div>
<div class='blk'><div class='cap'>Pick one power</div></div><div style='display:flex;gap:12px'><div class='blk power asc' style='flex:1;--r:{RAR[2]}'><p>Every 4th swing releases a slash wave</p></div><div class='blk power asc' style='flex:1;--r:{RAR[2]}'><p>Finishers: +20% damage for 4 s</p></div></div>
<div class='blk'><div class='cap'>Fodder 375 / 580 · 6 pieces chosen</div><div style='height:18px;background:#ffffff18;margin-top:8px;border-radius:9px'><div style='height:18px;width:65%;background:#ffd166;border-radius:9px'></div></div></div>
{"".join("<div class='li' style='left:%dpx;top:%dpx;--r:%s'>%s<div><b>%s</b><small>%s %s</small></div><div style='margin-left:auto;font:700 18px Raj;color:#ffd166'>%s</div></div>" % (30 + (i%2)*366, 320 + (i//2)*78, RAR[it["rar"]], pic(it,"p pic"), it["name"], pips(it["rar"]), GL[it["gr"]], "✓ 40" if i<6 else "") for i, it in enumerate(ITEMS[18:26]))}
<p class='down' style='position:absolute;left:30px;bottom:30px'>✕ Needs 1 Blade Fragment (you have 0)</p></div>
{keys(("A","Add / remove"),("Y","Auto-pick cheapest"),("START","Upgrade"),("B","Back"))}""", scale)


if __name__ == "__main__":
    only = sys.argv[1] if len(sys.argv) > 1 else ""
    scale = float(sys.argv[2]) if len(sys.argv) > 2 else 1.0
    a_screens(scale)
    b_screens(scale)
    c_screens(scale)
    import subprocess
    subprocess.run(["node", S + "/shoot.js", only, "" if scale == 1.0 else "_x%d" % round(scale * 100)], check=True)
