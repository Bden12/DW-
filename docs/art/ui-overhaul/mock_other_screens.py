"""Mockups (not the game) for the screens the owner had not seen: python3 mock2.py"""
import os, subprocess, sys
from PIL import Image, ImageFilter, ImageDraw, ImageFont
S = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, S)
import mock as M
OUT = M.OUT
for f in os.listdir(S + "/art2"):
    im = Image.open(S + "/art2/" + f)
    if f.startswith("title"):
        continue
    im = im.convert("RGBA"); im.crop(im.getchannel("A").point(lambda v: 255 if v > 8 else 0).getbbox()).save(OUT + "a/c_" + f)
# the title's backdrop without its menu: the right half of the shot, stretched and softened
t = Image.open(S + "/art2/title_options.png").convert("RGB")
t.crop((640, 0, 1600, 540)).resize((1600, 900)).filter(ImageFilter.GaussianBlur(4)).save(OUT + "a/title.jpg", quality=92)

CSS = M.C_CSS + """
.big{font:700 62px/1 Raj}.h{font:700 44px Raj;position:absolute;left:46px;top:24px;text-shadow:0 2px 8px #000}
.row{position:absolute;height:58px;border-radius:10px;background:#111f36;display:flex;align-items:center;gap:12px;padding:0 16px;font:700 20px Raj}
.row.sel{outline:3px solid #73e6ff;background:#173353}.row em{margin-left:auto;font-style:normal;color:#9fb0c6;font-size:17px}
.row .gold{color:#ffd166}.row .no{color:#ff9b84}
.txt{font-size:17px;line-height:1.5;color:#dbe4f0}
.ring2{position:absolute;border-radius:50%;border:3px solid #73e6ff;box-shadow:0 0 40px #73e6ff,inset 0 0 40px #73e6ff;opacity:.8}
"""
veil = lambda img="soft", g="linear-gradient(90deg,#05090f66,#05090ff0 55%)": "<img class='bg' src='a/%s.jpg'><div class='abs' style='inset:0;background:%s'></div>" % (img, g)
def who(name, x, y, h, w=420):
    return "<div class='ring2' style='left:%dpx;top:%dpx;width:%dpx;height:80px'></div><img class='abs' src='a/c_%s.png' style='left:%dpx;top:%dpx;width:%dpx;height:%dpx;object-fit:contain;object-position:bottom'>" % (x + 20, y + h - 50, w - 40, name, x, y, w, h)
def rows(items, x, y, w, sel=0, step=66, cols=1, gap=12):
    out = ""
    for i, (a, b, cls) in enumerate(items):
        out += "<div class='row %s' style='left:%dpx;top:%dpx;width:%dpx'>%s<em class='%s'>%s</em></div>" % ("sel" if i == sel else "", x + (i % cols) * (w + gap), y + (i // cols) * step, w, a, cls, b)
    return out
def glass(x, y, w, h, body, col="#73e6ff55"):
    return "<div class='glass' style='left:%dpx;top:%dpx;width:%dpx;height:%dpx;border-color:%s;padding:26px 30px;overflow:hidden'>%s</div>" % (x, y, w, h, col, body)
K = M.keys
pages = {}
def pg(name, body): pages[name] = body

# ---------- shops
goods = [("Bark Plate Alpha", "120 gold", "gold"), ("Tide Mail Alpha", "120 gold", "gold"), ("Cinder Coat Alpha", "120 gold", "gold"), ("Scout Board Alpha", "120 gold", "gold"),
         ("Sage Board Alpha", "120 gold", "gold"), ("Bulwark Board Alpha", "120 gold", "gold"), ("Bark Plate Beta", "✕ 450 gold", "no"), ("Tide Mail Beta", "✕ 450 gold", "no")]
armor_card = """<div style='text-align:center'><div style='width:190px;height:190px;margin:0 auto'>%s</div></div>
<div style='display:flex;justify-content:space-between'><span class='cap' style='color:#fff'>◆ Common</span><span class='cap' style='color:#fff'>α Alpha</span></div>
<div class='raj' style='font-size:32px;margin-top:6px'>Bark Plate Alpha</div><div class='cap dim'>Armor core · needs Lv 1</div>
<div class='raj' style='margin-top:10px'><span class='big'>26</span> <span class='cap'>DEF</span> <span class='up' style='font-size:26px'>▲ +26</span></div>
<div class='blk'><div class='cap'>Stats</div><p>+30 HP, +26 DEF, +2 SPI, +50 Ground res</p></div><div class='blk'><div class='cap'>Chips 0 / 1</div><p>1 empty slot</p></div>
<div class='abs raj' style='left:30px;right:30px;bottom:26px;background:#ffd166;color:#111;text-align:center;font-size:26px;padding:8px'>BUY · 120 GOLD</div>""" % M.emblem("core", "#dfe8f2")
tabs = lambda ts, y=96, x=842: "<div class='abs' style='left:%dpx;top:%dpx;white-space:nowrap'>%s</div>" % (x, y, "".join("<span class='pill %s'>%s</span>" % ("on" if i == 0 else "", t) for i, t in enumerate(ts)))
pg("shop1", veil() + "<div class='h'>Armory <span class='cap'>Hale the armorer</span></div>" + M.money() + who("keeper", 40, 180, 620, 360)
   + "<div class='abs glass txt' style='left:46px;top:800px;width:360px;padding:12px 18px'>“Cores take the hits, boards fine-tune you.”</div>"
   + tabs(["BUY", "SELL"], 100, 430) + rows(goods, 430, 160, 540, 0) + glass(1000, 96, 556, 750, armor_card) + K(("A", "Buy"), ("Y", "Sort"), ("LB RB", "Buy / Sell"), ("B", "Leave")))
pg("shop2", veil("blur", "radial-gradient(ellipse 900px 700px at 46% 45%,#0b1628cc,#04070df7)") + "<div class='h'>Armory</div>" + M.money()
   + rows(goods, 36, 120, 420, 0)
   + "<div class='ring2' style='left:560px;top:620px;width:480px;height:110px'></div><div class='abs' style='left:590px;top:180px;width:420px;height:420px'>%s</div><div class='abs raj' style='left:500px;width:600px;top:760px;text-align:center;font-size:34px'>◆ Bark Plate Alpha</div>" % M.emblem("core")
   + "<div class='abs' style='left:1150px;top:160px;width:400px'><div class='raj'><span class='big'>26</span> <span class='cap'>DEF</span> <span class='up' style='font-size:28px'>▲ +26</span></div><div class='blk'><p>+30 HP, +2 SPI, +50 Ground res</p><p>Needs Lv 1 · 1 empty chip slot</p></div><div class='raj' style='margin-top:40px;background:#ffd166;color:#111;text-align:center;font-size:28px;padding:10px'>BUY · 120 GOLD</div></div>"
   + K(("A", "Buy"), ("Y", "Sort"), ("B", "Leave")))

# ---------- equipment (C)
slots = M.c_slot(dict(rar=0, kind="w", fam="Longblade", name="Longblade"), 46, 200, "WEAPON", True) + M.c_slot(dict(rar=2, kind="core"), 46, 368, "CORE") + M.c_slot(dict(rar=1, kind="board"), 46, 536, "BOARD") + M.c_slot(dict(rar=3, kind="relic"), 640, 284, "RELIC 1") + M.c_slot(dict(rar=0, kind="relic"), 640, 452, "RELIC 2")
hero = "<div class='ring2' style='left:170px;top:660px;width:400px;height:90px'></div><img class='abs' src='a/hero.png' style='left:180px;top:200px;height:520px;width:390px;object-fit:contain'>"
build = [("Common Longblade Alpha", "WEAPON", ""), ("Bark Plate Beta", "ARMOR CORE", ""), ("Scout Board Alpha", "ARMOR BOARD", ""), ("Echo Edge", "RELIC 1", ""), ("Locked", "RELIC 2", ""), ("Spells", "Ember Bolt / Minor Mend", ""), ("Socket chips", "", ""), ("Quick slots", "", ""), ("Loadouts", "0 / 3", ""), ("Coat", "Snow", ""), ("Stats", "", ""), ("Passive and element trees", "VIEW", "")]
pg("equip", veil() + "<div class='h'>Cindrel <span class='cap'>Equipment · Level 24</span></div>" + M.money() + hero + slots + tabs(["GEAR", "BAG 60", "BUILD"]) + rows(build, 842, 160, 714, 0, 58) + K(("A", "Change"), ("LB RB", "Gear / Bag"), ("B", "Back")))

# ---------- shrines
forms = [("pyrefang", "Pyrefang", "READY"), ("magmaul", "Magmaul", "3 / 4"), ("flarelock", "Flarelock", "READY"), ("ashveil", "Ashveil", "2 / 3")]
info = """<div class='cap'>Advanced · Skirmisher · Hunter's arms</div><div class='raj' style='font-size:46px;color:#ffd166'>Pyrefang</div>
<p class='txt'>A lean fire-wolf with blades of flame along its jaw. Fast and sharp: it masters quick, precise weapons.</p>
<div class='blk'><div class='cap'>You need</div><p>✓ Level 15</p><p>✓ Tech 300 in any weapon type</p><p>✓ Clear the Drowned Spire</p></div>
<div class='blk'><div class='cap'>You gain</div><p class='up'>▲ +196 HP &nbsp; ▲ +42 STR &nbsp; ▲ +44 SPD</p></div>"""
cards = "".join("<div class='abs' style='left:%dpx;top:690px;width:190px;height:170px;background:#0d1728ee;border-radius:12px;text-align:center;%s'><img src='a/c_%s.png' style='height:118px;margin-top:8px'><div class='raj' style='font-size:18px'>%s · %s</div></div>" % (
    400 + i * 205, "outline:3px solid #73e6ff" if i == 0 else "", f, n, s) for i, (f, n, s) in enumerate(forms))
pg("shrine1", veil("blur", "radial-gradient(ellipse 800px 700px at 45% 40%,#2a1a0ccc,#04070df7)") + "<div class='h'>Evolution Shrine</div>" + M.money() + who("pyrefang", 520, 90, 600, 480) + glass(1100, 100, 460, 560, info, "#ffd16688") + cards
   + "<div class='abs txt' style='left:46px;top:200px;width:320px'>You are Cindrel.<br>Evolution is permanent: choosing one form closes the others.</div>" + K(("A", "Evolve"), ("Y", "Skill tree"), ("B", "Leave")))
pg("shrine2", veil() + "<div class='h'>Evolution Shrine</div>" + M.money() + who("cindrel", 40, 220, 440, 300) + "<div class='abs big' style='left:352px;top:430px;color:#73e6ff'>→</div>" + who("pyrefang", 420, 150, 560, 340)
   + tabs(["PYREFANG · READY", "MAGMAUL", "FLARELOCK", "ASHVEIL"], 100, 842) + glass(842, 160, 714, 690, info) + K(("A", "Evolve"), ("LB RB", "Form"), ("B", "Leave")))
modes = [("◉ Normal", "CURRENT", ""), ("🔒 Hard", "beat the Sovereign", ""), ("🔒 Very Hard", "Sovereign on Hard", ""), ("🔒 Nightmare", "Sovereign on Very Hard", ""), ("🔒 Overload", "Sovereign on Nightmare", "")]
pg("modes", veil() + "<div class='h'>Mode Stone <span class='cap'>Level, gear and records carry over</span></div>" + M.money() + who("cindrel", 180, 240, 460, 380) + rows(modes, 842, 120, 714, 1)
   + glass(842, 470, 714, 380, "<div class='cap'>Hard · locked</div><div class='raj' style='font-size:34px'>Enemies at your level +8</div><div class='blk'><p>More Rares and Elites, an extra enemy in every wave.</p><p>Drops up to Delta, Mythic possible.</p><p>A hidden room behind a cracked wall.</p></div><div class='blk'><div class='cap'>Opens when</div><p>The Zenith Sovereign falls on Normal.</p></div>") + K(("A", "Choose"), ("B", "Leave")))

# ---------- pause
menu = [("Equipment", "7 / 60", ""), ("Resume", "", ""), ("Quest log", "", ""), ("Compendium", "", ""), ("Options", "", ""), ("Controls", "", ""), ("Save game", "", ""), ("Quit to title", "", ""), ("⚠ New game…", "erases", "no")]
pg("pause1", veil() + "<div class='h'>Paused <span class='cap'>Cindrel · Level 24</span></div>" + M.money() + hero + "<div class='abs raj' style='left:60px;top:780px;font-size:24px'>ATK 18 &nbsp; HP 220 &nbsp; DEF 110 &nbsp; SPD 85</div>"
   + rows(menu, 960, 140, 596, 0, 74) + K(("A", "Select"), ("B", "Resume")))
pg("pause2", "<img class='bg' src='a/soft.jpg'><div class='abs' style='inset:0;background:#05090f88'></div><div class='abs raj' style='left:0;width:1600px;top:70px;text-align:center;font-size:56px;letter-spacing:.3em'>PAUSED</div>"
   + rows(menu, 580, 180, 440, 0, 68) + "<div class='abs cap' style='left:0;width:1600px;top:820px;text-align:center'>Break the Rotbloom at the gate</div>" + K(("A", "Select"), ("B", "Resume")))

# ---------- options
def bar(n): return "<span style='letter-spacing:2px;color:#73e6ff'>%s<span style='opacity:.25'>%s</span></span> %d%%" % ("▮" * n, "▮" * (10 - n), n * 10)
opts = [("Master volume", bar(8), ""), ("Music", bar(7), ""), ("Effects", bar(10), ""), ("Ambience", bar(8), ""), ("Display", "‹ Windowed ›", ""), ("V-Sync", "‹ On ›", ""), ("Graphics quality", "‹ High ›", ""), ("Render scale", "‹ 100% ›", ""), ("Frame limit", "‹ Off ›", "")]
help_ = "<div class='cap'>Master volume</div><p class='txt'>Everything you hear.</p>"
pg("options1", veil("soft", "#05090fe6") + "<div class='h'>Options</div>" + tabs(["SOUND & DISPLAY", "GAMEPLAY", "ACCESSIBILITY", "CONTROLS"], 100, 46) + rows(opts, 46, 170, 1040, 0, 70) + glass(1120, 170, 436, 620, help_) + K(("←→", "Change"), ("LB RB", "Tab"), ("B", "Back")))
pg("options2", veil() + "<div class='h'>Options</div>" + who("cindrel", 180, 260, 440, 360) + rows(opts, 760, 100, 796, 0, 66) + glass(760, 710, 796, 130, help_) + K(("←→", "Change"), ("B", "Back")))
pg("title_options", veil("title", "linear-gradient(90deg,#05090fee 40%,#05090f33 70%)") + "<div class='abs raj' style='left:46px;top:34px;font-size:64px;letter-spacing:.12em;color:#bfefff'>EVOSHARD</div>" + tabs(["SOUND & DISPLAY", "GAMEPLAY", "ACCESSIBILITY", "CONTROLS"], 138, 46) + rows(opts, 46, 210, 860, 0, 64) + glass(930, 700, 400, 100, help_) + K(("←→", "Change"), ("LB RB", "Tab"), ("B", "Back")))

# ---------- quest log
quests = [("▶ Break the Rotbloom at the gate", "NOW", ""), ("✓ Talk to the Shardkeeper", "DONE", ""), ("✓ Find Scout Tamsin in Saltmere", "DONE", ""), ("✓ Reach the Drowned Spire's gate", "DONE", ""), ("🔒 ? ? ?", "3 ahead", ""), ("◇ Ordeal: The Tide Bell", "ANY TIME", "")]
now = "<div class='cap'>Now · chapter 1</div><div class='raj' style='font-size:34px'>Break the Rotbloom at the gate</div><p class='txt'>Touch the waystone, build wards beside the red lanes and keep the Wardheart standing.</p>"
pg("quest1", veil() + "<div class='h'>Quest log <span class='cap'>The Drowned Light</span></div>" + M.money() + who("keeper_shard", 120, 180, 620, 420) + rows(quests, 760, 100, 796, 0) + glass(760, 520, 796, 320, now) + K(("A", "Read"), ("B", "Back")))
path = ""
for i, (n, s, c) in enumerate([("Talk to the Shardkeeper", "DONE", 0), ("Find Scout Tamsin", "DONE", 0), ("Reach the Spire's gate", "DONE", 0), ("Break the Rotbloom", "NOW", 1), ("? ? ?", "AHEAD", 2), ("? ? ?", "AHEAD", 2)]):
    x = 110 + i * 260
    path += "<div class='abs' style='left:%dpx;top:300px;width:90px;height:90px;border-radius:50%%;border:4px solid %s;background:%s;font:700 40px/80px Raj;text-align:center'>%s</div><div class='abs raj' style='left:%dpx;top:410px;width:230px;text-align:center;font-size:19px'>%s<br><span class='cap'>%s</span></div>" % (
        x, ["#73e6ff", "#ffd166", "#4a5a74"][c], "#173353" if c == 1 else "#0d1728", ["✓", "▶", "?"][c], x - 70, n, s)
pg("quest2", veil("blur", "#05090fdd") + "<div class='h'>The Drowned Light</div>" + M.money() + "<div class='abs' style='left:150px;top:344px;width:1300px;height:5px;background:#33486a'></div>" + path + glass(260, 540, 1080, 290, now) + K(("←→", "Step"), ("B", "Back")))

# ---------- compendium
comp = [("Search, and words A to Z", "", ""), ("Gristlehop", "met", ""), ("Rustcarapace", "met", ""), ("Mirebulb", "met", ""), ("Stormwing", "? ? ?", ""), ("Warcaller", "? ? ?", ""), ("Spire Leviathan", "boss", ""), ("Custodian", "? ? ?", "")]
facts = "<div class='cap'>Enemy · Saltmere Flats</div><div class='raj' style='font-size:40px'>Gristlehop</div><div class='blk'><div class='cap'>How it fights</div><p>Circles, then leaps. It crouches before every leap: that is your moment.</p></div><div class='blk'><div class='cap'>Weak to</div><p>Fire</p></div><div class='blk'><div class='cap'>You have beaten</div><p>20</p></div>"
pg("comp1", veil("blur", "radial-gradient(ellipse 900px 700px at 46% 45%,#0b1628cc,#04070df7)") + "<div class='h'>Compendium</div>" + tabs(["ENEMIES", "GEAR", "FIGHTING", "PLACES"], 36, 420) + rows(comp, 36, 120, 420, 1) + who("gristlehop", 520, 150, 640, 540) + glass(1120, 120, 436, 720, facts) + K(("A", "Turn model"), ("F", "Search"), ("B", "Back")))
secs = [("Search, and words A to Z", "F", ""), ("New players", "7", ""), ("Stats, levels and tech", "19", ""), ("Damage, guard and parry", "5", ""), ("Status effects", "38", ""), ("Weapons and their perks", "33", ""), ("Armor, chips and relics", "14", "")]
read = "<div class='raj' style='font-size:38px'>Damage, guard and parry</div><div style='column-count:2;column-gap:40px;margin-top:14px' class='txt'><div class='cap'>Guard</div><p>Hold the guard button to take less from blows that come from the front. Guard cannot stop an unblockable strike: its sign is different.</p><br><div class='cap' style='break-before:column'>Parry</div><p>Press guard just as the blow lands. The attacker is staggered and your next hits strike harder.</p><br><div class='cap'>Break gauge</div><p>Bosses have a gauge under their health. Fill it to topple them.</p></div>"
pg("comp2", veil("soft", "#05090fe6") + "<div class='h'>Compendium</div>" + rows(secs, 46, 120, 460, 3) + glass(540, 120, 1016, 720, read) + K(("A", "Open"), ("R-STICK", "Read"), ("F", "Search"), ("B", "Back")))

for n, b in pages.items():
    M.page("x_" + n, CSS, b, 1.0)
open(S + "/shoot2.js", "w").write("""const {chromium}=require('playwright');(async()=>{const b=await chromium.launch({args:['--allow-file-access-from-files']});const p=await b.newPage({viewport:{width:1600,height:900}});
for(const n of %s){await p.goto('file://%sx_'+n+'.html');await p.waitForTimeout(400);await p.screenshot({path:'%sx_'+n+'.png'});}await b.close();})();""" % (list(pages), OUT, OUT))
subprocess.run(["node", S + "/shoot2.js"], check=True)

def sheet(name, title, parts):
    F = S + "/fonts/Rajdhani-Bold.ttf"
    ims = [(c, Image.open(OUT + "x_" + p + ".png").convert("RGB")) for c, p in parts]
    out = Image.new("RGB", (1600, 110 + sum(970 for _ in ims)), (255, 255, 255)); d = ImageDraw.Draw(out)
    d.text((24, 20), title, font=ImageFont.truetype(F, 62), fill=(10, 20, 35)); y = 110
    for c, i in ims:
        d.text((24, y + 12), c, font=ImageFont.truetype(F, 44), fill=(20, 60, 110)); y += 70; out.paste(i, (0, y)); y += 900
    out.save(S + "/out2/" + name + ".jpg", quality=86)
os.makedirs(S + "/out2", exist_ok=True)
sheet("1-shops-equipment", "1 · SHOPS AND EQUIPMENT (mockups)", [("Shops, option 1: keeper + list + item card  (MY PICK)", "shop1"), ("Shops, option 2: item in the middle", "shop2"), ("Equipment: same as your bag (C)  (MY PICK)", "equip")])
sheet("2-shrines", "2 · SHRINES (mockups)", [("Evolution Shrine, option 1: the new form huge  (MY PICK)", "shrine1"), ("Evolution Shrine, option 2: before and after", "shrine2"), ("Mode Stone, in the C style  (MY PICK)", "modes")])
sheet("3-pause-options", "3 · PAUSE AND OPTIONS (mockups)", [("Pause, option 1: your creature + menu  (MY PICK)", "pause1"), ("Pause, option 2: simple centred list", "pause2"), ("Options, option 1: tabs and wide rows  (MY PICK)", "options1"), ("Options, option 2: creature beside them", "options2"), ("Title screen options: option 1 over the title view", "title_options")])
sheet("4-quests-compendium", "4 · QUEST LOG AND COMPENDIUM (mockups)", [("Quest log, option 1: the Shardkeeper + your list  (MY PICK)", "quest1"), ("Quest log, option 2: a path of steps", "quest2"), ("Compendium creatures: big model  (MY PICK)", "comp1"), ("Compendium text pages: wide reading page  (MY PICK)", "comp2")])
print("ok")
