{
// Store and contact links. Leave a value empty until it is real: an empty link hides its button or row.
// With a Steam page, every "Watch the trailer" button becomes "Wishlist on Steam" (trailer stays in the page).
const LINKS = {
  steam: "",        // e.g. https://store.steampowered.com/app/<id>/EvoShard/
  developer: "",    // studio or developer name for the press fact sheet
  pressEmail: "",   // press contact, shown as text and as a mailto link
};

// One run: shot id (media/<id>.jpg), title, text.
const STEPS = [
  ["camp", "Gear up", "The Frontier Camp is an aether-tech outpost and the one safe place on the Frontier. Shops, the Forge, the Evolution Shrine and the Realm Portal."],
  ["vista", "Cross the wilds", "Saltmere Flats winds from camp to the dungeon: trestle bridges over chasms, a reedy marsh, roaming packs, and events that change every trip."],
  ["ambush", "Delve", "Inside the Drowned Spire the doors seal behind you, the waves pour in, and the floor itself turns against you."],
  ["evolve", "Bring it home", "Every fallen creature bursts into shards. Carry them back, turn them into strength, and evolve when you are ready."],
];

// Regions: name, still, clip ("" = still only), boss portrait (media/c_<id>.webp), boss name, text, the way through, levels on Normal.
const REGIONS = [
  ["Saltmere Flats", "vista", "", "spire_leviathan", "Spire Leviathan",
    "Trestle bridges over chasms, a reedy marsh and roaming packs, with events that change every trip. Break through the Gate Siege to reach a flooded labyrinth of ambushes, levers and hollow walls.",
    ["Saltmere Flats", "Gate Siege", "Drowned Spire"], "3 to 17"],
  ["Gloamfen", "stilthome", "", "gloam_matriarch", "Gloam Matriarch",
    "A swamp gone wrong around the village of Stilthome. Three Bloom Idols stand behind jump courses over the mire. Bring them down to open the causeway, and the rot below it.",
    ["Gloamfen", "Blight Siege", "Blightroot Hollow"], "22 to 36"],
  ["Aetherworks Grounds", "robots", "robots", "specimen_zero", "Specimen Zero",
    "A decayed laboratory whose robots never stopped working. Dodge laser posts, keep the alarm quiet, ride the launch pads, and climb the Reactor to meet what was made there.",
    ["Aetherworks Grounds", "Lockdown Siege", "The Crucible"], "38 to 43"],
  ["Skyreach Isles", "starhook", "starhook", "zenith_sovereign", "Zenith Sovereign",
    "Broken islands under a silver moon. Swing between stars with the Starhook, burn paths open with the Sunlens, and beat three royal guardians to earn the way into the Citadel.",
    ["Skyreach Isles", "Three sanctums", "Orrery Citadel"], "54 to 58"],
];

// Status reactions (Reactions, Tuning.REACTIONS): two statuses, name, text, clip (media/fx_<id>.mp4 and .jpg).
const REACTIONS = [
  ["Chill", "Burn", "Shatter", "The ice bursts into steam and shards, and leaves the target Exposed.", "shatter"],
  ["Shock", "Chill", "Conduct", "The charge arcs to every Chilled enemy nearby and leaves them Numb.", "conduct"],
  ["Poison", "Burn", "Blight Flare", "The poison catches fire and bursts over everything close by.", "blight"],
  ["Shock", "Burn", "Overload", "A blast that hurts everything around the target and leaves it Weakened.", "overload"],
  ["Weaken", "Exposed", "Sunder", "The target staggers, then takes 30% more damage for four seconds.", "sunder"],
  ["Shock", "Bleed", "Arc Bleed", "The bleed jumps to two enemies nearby.", "arc_bleed"],
];

// The eight weapon types and their families (SliceContent weapons).
const FAMILIES = [
  ["Slash", "Longblade, Twinblades, Greatblade, Thin Axe"],
  ["Pierce", "Spear, Rapier, Lance"],
  ["Blunt", "Double-Head Axe, Honed Axe"],
  ["Crush", "Warhammer, Mace, Flail"],
  ["Shot", "Handcannon, Rifle, Scattergun"],
  ["Blast", "Launcher, Lobber, Burner"],
  ["Force", "Gauntlets, Talons, Breakers"],
  ["Cast", "Staff, Wand"],
];

// Forms: portrait id, name, what it fights with, text. The first is the starter.
const FORMS = [
  ["cindrel", "Cindrel", "Where you begin", "A small fox with a flame for a tail. Tries everything, and learns from all of it."],
  ["pyrefang", "Pyrefang", "Quick, precise weapons", "Lean and fast. A hunter that wins by landing the right cut first."],
  ["magmaul", "Magmaul", "The heaviest weapons", "Mass, fists and cracks of magma. It asks for great strength and a fast Spire clear."],
  ["flarelock", "Flarelock", "Guns", "Fights from range with handcannons, rifles and launchers."],
  ["ashveil", "Ashveil", "Staff, wand and spells", "A caster in a mantle of ash."],
];

const SYSTEMS = [
  ["Skill trees", "One for your form, an ascendancy beyond it, and five element trees: Fire, Water, Thunder, Dark and Ground."],
  ["Chips and relics", "Slot chips into your gear for stats, triggers or risky glass bonuses, and wear two of 64 relics."],
  ["Loot", "Seven grades from Alpha to Omega and five rarities from Common to Mythic. Prime weapons climb to +10."],
  ["The Forge", "Reroll a line, masterwork a piece through ten marks, or imprint a Prime effect."],
  ["The Blightwell", "Corrupt a piece you love. It might ascend. It might shatter."],
  ["Spells", "Learn two in every region, from Maelstrom to Falling Star, and take two into a fight."],
  ["Weapon mastery", "Every family has its own perks to unlock by using it."],
  ["Loadouts", "Save three complete builds and swap between them."],
];

// Every boss and mini-boss: portrait id, name, where.
const BOSSES = [
  ["sluiceguard", "Sluiceguard", "Drowned Spire"], ["spire_leviathan", "Spire Leviathan", "Drowned Spire"],
  ["thornwarden", "Thornwarden", "Blightroot Hollow"], ["gloam_matriarch", "Gloam Matriarch", "Blightroot Hollow"],
  ["patient_nine", "Patient Nine", "The Crucible"], ["custodian", "Custodian", "The Crucible"],
  ["specimen_zero", "Specimen Zero", "The Crucible"], ["solarch", "Solarch", "Dawn Sanctum"],
  ["lunarch", "Lunarch", "Moonwell Sanctum"], ["astrarch", "Astrarch", "Starfall Sanctum"],
  ["zenith_sovereign", "Zenith Sovereign", "Orrery Citadel"], ["tolmarrow", "Tolmarrow", "Sunken Belfry"],
  ["bellwether", "Bellwether", "Wether Barrow"], ["klaxon", "Klaxon", "Strike Floor"],
  ["vesper", "Vesper", "The Nadir"], ["lode_warden", "Lode Warden", "Lantern Deep"],
];

// The four region bosses on film: still and clip, caption.
const BOSS_FILMS = [["storm", "The Spire Leviathan"], ["matriarch", "The Gloam Matriarch"], ["zero", "Specimen Zero"], ["sovereign", "The Zenith Sovereign"]];

// Trials: still and clip, title, text.
const TRIALS = [
  ["siege", "Sieges", "Hold the line in front of the first three dungeons. Build six kinds of ward, from Frost Spires to Sentinel Posts, and choose which way each one grows."],
  ["bell", "Ordeals", "One in every region. Each tests one skill, parrying, status reactions or movement, and the last tests all three. Win any of them to open the keystones in your tree."],
  ["climb", "Jump courses", "Moving platforms, launch pads and long drops, from the Broken Aqueduct to the Reactor Climb."],
];

const MODES = [
  ["Second floors", "On Hard, below each region's dungeon", "Four hidden floors with three puzzles each and a bell-cursed boss at the end."],
  ["Distorted dungeons", "On Hard, in any dungeon you've cleared", "The dungeon you know, with twists that change its rules."],
  ["The Lantern Deep", "After the Spire Leviathan", "Lead a lamp beetle down through four kinds of cave. Past the Lode Warden at depth 12, it never ends."],
  ["Overload", "After the Zenith Sovereign on Nightmare", "Difficulty levels with no top."],
  ["Aether Faults", "Together with Overload", "Six rooms and a Warden against an 11-minute clock. Run codes and a weekly Fault let you race a friend through the same one."],
  ["The Long Wager", "After the Zenith Sovereign", "An early version of a new mode, still growing."],
];

// Gallery: shot id, caption.
const SHOTS = [
  ["vista", "Saltmere Flats, the open country between camp and the dungeon"],
  ["matriarch", "The Gloam Matriarch in her lily court"],
  ["robots", "Pyrefang against a lab squad in the Aetherworks"],
  ["sovereign", "The Zenith Sovereign on the great orrery"],
  ["camp", "The Frontier Camp and its Realm Portal"],
  ["deep_crystal", "The Crystal Galleries of the Lantern Deep"],
  ["counter", "Three parries in a row release a Counterburst"],
  ["storm", "The Spire Leviathan calls down the storm"],
  ["zero", "Specimen Zero winds up"],
  ["starhook", "The Starhook zips you from star to star"],
  ["gate", "The gate of the Drowned Spire"],
  ["ambush", "An ambush room in the Drowned Spire"],
  ["chasm", "Old trestle bridges over the chasms"],
  ["fight", "An Elite-led pack on the meadow"],
  ["reward", "Loot beams from a burst chest"],
  ["evolve", "Evolution at the camp shrine"],
];

const $ = (s) => document.querySelector(s);
const esc = (s) => String(s).replace(/[&<>"']/g, (c) => ({"&":"&amp;","<":"&lt;",">":"&gt;",'"':"&quot;","'":"&#39;"}[c]));
const img = (id, alt, w) => `<img src="media/${id}.jpg" srcset="media/${id}-960.jpg 960w, media/${id}.jpg 1920w" sizes="${w}" alt="${esc(alt)}" loading="lazy" decoding="async">`;

$("#steps").innerHTML = STEPS.map(([id, t, p]) =>
  `<li class="step">${img(id, t, "(max-width:900px) 50vw, 300px")}<i aria-hidden="true"></i><h3>${esc(t)}</h3><p>${esc(p)}</p></li>`).join("");

// Portraits: real sizes, so nothing jumps while they load. From tools/site_portraits.gd.
const CUT = {
  ashveil: [640, 665], astrarch: [217, 433], bellwether: [416, 522], cindrel: [381, 760], custodian: [395, 618],
  flarelock: [516, 760], gloam_matriarch: [478, 519], klaxon: [609, 565], lode_warden: [679, 540], lunarch: [358, 231],
  magmaul: [609, 721], patient_nine: [378, 760], pyrefang: [395, 760], sluiceguard: [618, 760], solarch: [610, 415],
  specimen_zero: [353, 483], spire_leviathan: [760, 656], thornwarden: [510, 760], tolmarrow: [498, 450],
  vesper: [685, 392], zenith_sovereign: [361, 760],
};
const cut = (id, alt) => `<img src="media/c_${id}.webp" width="${CUT[id][0]}" height="${CUT[id][1]}" alt="${esc(alt)}" loading="lazy" decoding="async">`;
const clip = (id, alt) => `<video class="clip" muted loop playsinline preload="none" poster="media/${id}-960.jpg" aria-label="${esc(alt)}"><source src="media/${id}.mp4" type="video/mp4"></video>`;

$("#region-list").innerHTML = REGIONS.map(([t, id, vid, boss, bname, p, way, lv]) => `
  <article class="region">
    <div class="shot">${vid ? clip(vid, t) : img(id, t, "(max-width:900px) 100vw, 820px")}</div>
    <figure class="boss">${cut(boss, bname)}<figcaption>${esc(bname)}</figcaption></figure>
    <div class="region-in"><h3>${esc(t)}</h3><p>${esc(p)}</p>
      <ol class="way" aria-label="The way through">${way.map((x) => `<li>${esc(x)}</li>`).join("")}</ol>
      <p class="lv">Levels ${esc(lv)} on Normal</p></div>
  </article>`).join("");

$("#families").innerHTML = FAMILIES.map(([t, f]) => `<div><dt>${t}</dt><dd>${f}</dd></div>`).join("");
$("#form-row").innerHTML = FORMS.map(([id, n, arms, p]) =>
  `<article class="form ${id}"><div class="stand">${cut(id, n)}</div><h3>${n}</h3><p class="arms">${esc(arms)}</p><p>${esc(p)}</p></article>`).join("");
$("#systems").innerHTML = SYSTEMS.map(([t, p]) => `<div><dt>${esc(t)}</dt><dd>${esc(p)}</dd></div>`).join("");
$("#boss-films").innerHTML = BOSS_FILMS.map(([id, t]) => `<figure><div class="shot">${clip(id, t)}</div><figcaption>${t}</figcaption></figure>`).join("");
$("#boss-grid").innerHTML = BOSSES.map(([id, n, w]) => `<li><div class="stand">${cut(id, n)}</div><b>${n}</b><span>${w}</span></li>`).join("");
$("#trio").innerHTML = TRIALS.map(([id, t, p]) => `<article><div class="shot">${clip(id, t)}</div><h3>${t}</h3><p>${esc(p)}</p></article>`).join("");
$("#modes").innerHTML = MODES.map(([t, o, p]) => `<tr><th scope="row">${esc(t)}</th><td>${esc(o)}</td><td>${esc(p)}</td></tr>`).join("");

$("#rail").innerHTML = SHOTS.map(([id, cap], i) =>
  `<figure><button data-i="${i}" aria-label="View full size: ${esc(cap)}">${img(id, cap, "(max-width:900px) 78vw, 760px")}</button><figcaption>${esc(cap)}</figcaption></figure>`).join("");

// Links that only show once they are real.
if (LINKS.steam) {
  for (const a of document.querySelectorAll(".cta-main")) {
    a.href = LINKS.steam; a.rel = "noopener"; a.target = "_blank";
    const label = a.querySelector("span"); (label || a).textContent = "Wishlist on Steam";
  }
}
if (LINKS.developer) { $("#dev-name").textContent = LINKS.developer; $("#dev-row").hidden = false; }
if (LINKS.pressEmail) {
  const a = document.createElement("a"); a.href = "mailto:" + LINKS.pressEmail; a.textContent = LINKS.pressEmail;
  $("#contact").append(a); $("#contact-row").hidden = false;
}

// The bar turns solid once the hero is behind it.
const nav = $(".nav");
const onScroll = () => nav.classList.toggle("solid", scrollY > innerHeight * 0.6);
addEventListener("scroll", onScroll, { passive: true }); onScroll();

// Motion: the hero loop and the feature clips stop under reduced motion; clips play only on screen.
const still = matchMedia("(prefers-reduced-motion: reduce)");
const hero = $("#hero-video");
const setHero = () => { if (still.matches) { hero.pause(); hero.removeAttribute("autoplay"); } else hero.play().catch(() => {}); };
setHero(); still.addEventListener?.("change", setHero);
const clipWatch = new IntersectionObserver((es) => {
  for (const e of es) {
    if (e.isIntersecting && !still.matches) e.target.play().catch(() => {});
    else e.target.pause();
  }
}, { threshold: 0.35 });
document.querySelectorAll(".clip").forEach((v) => clipWatch.observe(v));
// The reaction mixer: pick two statuses. A first pick marks the ones it reacts with.
const STATUSES = [...new Set(REACTIONS.flatMap((r) => [r[0], r[1]]))];
let picked = ["Chill", "Burn"], mixSeen = false;
const mixVid = $("#mix-video");
const partners = (s) => REACTIONS.filter((r) => r[0] === s || r[1] === s).map((r) => (r[0] === s ? r[1] : r[0]));
const list = (a) => (a.length > 2 ? a.slice(0, -1).join(", ") + " and " + a[a.length - 1] : a.join(" and "));
$("#mix-chips").innerHTML = STATUSES.map((s) => `<button type="button" data-s="${s}">${s}</button>`).join("");
const mix = () => {
  for (const b of $("#mix-chips").children) {
    const s = b.dataset.s;
    b.setAttribute("aria-pressed", picked.includes(s));
    b.classList.toggle("fits", picked.length === 1 && partners(picked[0]).includes(s));
  }
  const r = picked.length === 2 && REACTIONS.find((x) => picked.includes(x[0]) && picked.includes(x[1]));
  $("#mix-name").textContent = r ? r[2] : picked.length === 2 ? "No reaction" : picked.length ? `${picked[0]} + ?` : "Pick a status";
  $("#mix-text").textContent = r ? r[3] : picked.length ? `${picked[0]} reacts with ${list(partners(picked[0]))}.` : "Any of them will do.";
  if (r) {
    mixVid.poster = `media/fx_${r[4]}.jpg`; mixVid.src = `media/fx_${r[4]}.mp4`;
    if (mixSeen && !still.matches) mixVid.play().catch(() => {});
  }
};
new IntersectionObserver(([e]) => {
  mixSeen = e.isIntersecting;
  if (mixSeen && !still.matches) mixVid.play().catch(() => {}); else mixVid.pause();
}, { threshold: 0.35 }).observe(mixVid);
$("#mix-chips").addEventListener("click", (e) => {
  const s = e.target.closest("button")?.dataset.s; if (!s) return;
  if (picked.length === 2) picked = [s];
  else picked = picked.includes(s) ? picked.filter((x) => x !== s) : [...picked, s];
  mix();
});
mix();

// Starting a trailer pauses the hero loop behind the page, and the other trailer.
const films = [$("#trailer-video"), $("#combat-video")];
for (const v of films) v.addEventListener("play", () => { hero.pause(); for (const o of films) if (o !== v) o.pause(); });

// Gallery: arrows, keys, full-size viewer.
const rail = $("#rail");
const step = (d) => {
  const f = rail.querySelector("figure"); if (!f) return;
  rail.scrollBy({ left: d * (f.getBoundingClientRect().width + 18), behavior: still.matches ? "auto" : "smooth" });
};
$("#prev").addEventListener("click", () => step(-1));
$("#next").addEventListener("click", () => step(1));
rail.addEventListener("keydown", (e) => {
  if (e.key === "ArrowLeft") { e.preventDefault(); step(-1); }
  if (e.key === "ArrowRight") { e.preventDefault(); step(1); }
});
const dlg = $("#viewer");
let cur = 0;
const show = (i) => {
  cur = (i + SHOTS.length) % SHOTS.length;
  const [id, cap] = SHOTS[cur];
  $("#viewer-img").src = `media/${id}.jpg`; $("#viewer-img").alt = cap; $("#viewer-cap").textContent = cap;
};
rail.addEventListener("click", (e) => {
  const b = e.target.closest("button[data-i]"); if (!b) return;
  show(+b.dataset.i);
  if (dlg.showModal) dlg.showModal(); else dlg.setAttribute("open", "");
});
$("#viewer-close").addEventListener("click", () => dlg.close());
dlg.addEventListener("click", (e) => { if (e.target === dlg) dlg.close(); });
dlg.addEventListener("keydown", (e) => {
  if (e.key === "ArrowLeft") show(cur - 1);
  if (e.key === "ArrowRight") show(cur + 1);
});
}
