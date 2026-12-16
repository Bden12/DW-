{
// Store and contact links. Leave a value empty until it is real: an empty link hides its button or row.
// With a Steam page, every "Watch the trailer" button becomes "Wishlist on Steam" (trailer stays in the page).
const LINKS = {
  steam: "",        // e.g. https://store.steampowered.com/app/<id>/ShardFall/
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

// Features: shot id, optional clip (media/<clip>.mp4, plays while on screen), title, text, points.
const FEATURES = [
  ["weapons", "weapons", "Use it to master it",
    "There are no skill points. Every weapon type has its own tech level that grows with each hit, and the weapons you can equip follow from what you have practised.",
    ["21 weapon families, each with its own combo, finisher and charged blow",
     "Light blades are quick and slip past blows; heavy ones hit like a falling wall",
     "Guns with an aim mode and special rounds"]],
  ["evolve", "", "Evolve your way",
    "Cindrel, the fox you start as, crystallizes into a new form once your habits are strong enough. The choice is permanent, and it shows.",
    ["Pyrefang: lean, fast and all blades, for those who slash",
     "Magmaul: mass, fists and cracks of magma, for those who smash",
     "Take one and the other closes for good; level, gear and shards carry over"]],
  ["ambush", "ambush", "Dungeons that close around you",
    "Step into the wrong room and the gates slam shut until every wave is down. The Drowned Spire is a flooded labyrinth of ambushes, levers, keys and shortcuts.",
    ["Floors that fight back: shock panels, geyser vents and mire, each warning before it hurts",
     "Hollow walls hide treasure nooks and trials",
     "Shrines heal you and hold your place"]],
  ["storm", "storm", "A boss that rewrites the fight",
    "The Spire Leviathan telegraphs every attack, and every attack leaves an opening. Break its guard and its crown, and survive three phases that change the arena under your feet.",
    ["Read the tell, punish the opening",
     "A break gauge and a crown you can shatter",
     "Lightning tiles, then the flood"]],
  ["fight", "fight", "The deeper you go, the harder it gets",
    "Clear a mode to open the next: Normal, Hard, Very Hard, then Nightmare. Rarer variants, tougher packs and better loot come with every step.",
    ["Rare, Elite and Super Elite variants, and packs led by commanders",
     "Elemental affinities: venom, ember, frost and shade",
     "Loot from common to mythic"]],
];

// Gallery: shot id, caption.
const SHOTS = [
  ["vista", "Saltmere Flats, the open country between camp and the dungeon"],
  ["camp", "The Frontier Camp and its Realm Portal"],
  ["gate", "The gate of the Drowned Spire"],
  ["chasm", "Old trestle bridges over the chasms"],
  ["meteor", "A field event: a shard meteor comes down"],
  ["fight", "An Elite-led pack on the meadow"],
  ["reward", "Loot beams from a burst chest"],
  ["ambush", "An ambush room in the Drowned Spire"],
  ["shock", "Shock panels flicker before they go live"],
  ["storm", "The Spire Leviathan calls down the storm"],
  ["crown", "Phase three: the crown breaks and the arena floods"],
  ["evolve", "Evolution at the camp shrine"],
];

const $ = (s) => document.querySelector(s);
const esc = (s) => String(s).replace(/[&<>"']/g, (c) => ({"&":"&amp;","<":"&lt;",">":"&gt;",'"':"&quot;","'":"&#39;"}[c]));
const img = (id, alt, w) => `<img src="media/${id}.jpg" srcset="media/${id}-960.jpg 960w, media/${id}.jpg 1920w" sizes="${w}" alt="${esc(alt)}" loading="lazy" decoding="async">`;

$("#steps").innerHTML = STEPS.map(([id, t, p]) =>
  `<li class="step">${img(id, t, "(max-width:900px) 50vw, 300px")}<i aria-hidden="true"></i><h3>${esc(t)}</h3><p>${esc(p)}</p></li>`).join("");

$("#feature-list").innerHTML = FEATURES.map(([id, clip, t, p, pts]) => `
  <article class="feat">
    <div class="shot">${clip
      ? `<video class="clip" muted loop playsinline preload="none" poster="media/${id}-960.jpg" aria-label="${esc(t)}"><source src="media/${clip}.mp4" type="video/mp4"></video>`
      : img(id, t, "(max-width:820px) 100vw, 680px")}</div>
    <div><h2>${esc(t)}</h2><p>${esc(p)}</p><ul>${pts.map((x) => `<li>${esc(x)}</li>`).join("")}</ul></div>
  </article>`).join("");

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
// Starting the trailer pauses the hero loop behind the page.
$("#trailer-video").addEventListener("play", () => hero.pause());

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
