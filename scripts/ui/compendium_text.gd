class_name CompendiumText
extends RefCounted
## All the prose of the Compendium (step 107, playtest M8) in one place. Numbers are never typed
## here: every figure is read from Tuning, DamageCalc, StatusEffects, Affinity, WeaponDef, ... when
## the text is built, so a balance change shows up in the book. A new stat, status, weapon family,
## enemy kind, hazard or mode needs an entry here; tests/unit/test_compendium.gd checks each.
## Short per-stat lines are shared with the menus (StatHelp, ChipHelp).

const B := preload("res://scripts/ui/compendium_bb.gd")

## In a stat body: everything after this is reference tables, shown after the worked example.
const REF := "\u0001"

## The sections, in the order of the root page, each under its `group` heading. `icon` is a UiIcon kind.
const SECTIONS := [
	{"id": "start", "title": "New players", "icon": "new",
		"blurb": "Start here: seven short pages with all you need for your first hours. The rest of the book has the details."},
	{"id": "guide", "title": "Check-up and field guide", "icon": "flag",
		"blurb": "What your save has waiting, help with common problems, what to bring where, boss fights, the marks on the screen, and where to get things."},
	{"id": "stats", "title": "Stats, levels and tech", "icon": "stats", "group": "Your character",
		"blurb": "Every number on your character sheet: what it does, the rule behind it, and a worked example with your own numbers."},
	{"id": "builds", "title": "Forms, trees and traits", "icon": "evolve", "group": "Your character",
		"blurb": "How a build fits together, forms and evolution, traits, passive and element trees, and ascendancy."},
	{"id": "spells", "title": "Spells", "icon": "spell", "group": "Your character",
		"blurb": "How spells work, and every spell: from your form, learned in a dungeon, or granted by armor."},
	{"id": "damage", "title": "Damage, guard and parry", "icon": "weapon", "group": "Fighting",
		"blurb": "One weapon hit from start to finish, step by step, what hits you back, and how to stop it."},
	{"id": "elements", "title": "Elements and resistance", "icon": "shot", "group": "Fighting",
		"blurb": "Weapon types, the five elements, affinities, and what weak, resist and immune multiply by."},
	{"id": "status", "title": "Status effects", "icon": "st_burn", "group": "Fighting",
		"blurb": "Every burn, chill and buff: what it does, how long it lasts and how to get rid of it. Then the reactions two of them make."},
	{"id": "weapons", "title": "Weapons and their perks", "icon": "slash", "group": "Gear",
		"blurb": "Every weapon family by type, with its combo, finisher, grades, Prime choices, relics and reactions. Then every weapon perk."},
	{"id": "gear", "title": "Armor, chips and relics", "icon": "chip", "group": "Gear",
		"blurb": "Rarity, grades, affixes, Prime and glass gear; armor and its perks; chips; relics and boss uniques."},
	{"id": "craft", "title": "Forge, shops and money", "icon": "upgrade", "group": "Gear",
		"blurb": "What each material is for, what the Forge and the Blightwell do to a piece, targeted chests, the Curio Trader, shards, prices and dismantling."},
	{"id": "supplies", "title": "Disks and tools", "icon": "disk", "group": "Gear",
		"blurb": "What goes on your quick slots, what the Lantern Deep sells, and the two tools."},
	{"id": "world", "title": "Camp, regions and goals", "icon": "map", "group": "The world",
		"blurb": "What each device in camp is for, the regions, what fields and dungeons hold, the Ledger of goals and the gate siege."},
	{"id": "enemies", "title": "Enemies", "icon": "enemy", "group": "The world",
		"blurb": "Every kind you have met, with numbers at your current mode, weak points and how to answer its tell."},
	{"id": "modifiers", "title": "Enemy ranks and modes", "icon": "mode", "group": "The world",
		"blurb": "Rare, Elite and Super Elite enemies, their traits and colours, packs, and the four difficulty modes."},
	{"id": "hazards", "title": "Hazards", "icon": "hazard", "group": "The world",
		"blurb": "The floor that fights back: how each hazard warns you and what it does."},
	{"id": "endgame", "title": "The endgame", "icon": "corrupt", "group": "And more",
		"blurb": "The road to a top weapon, and every endgame activity: what it pays, and why you want it."},
	{"id": "more", "title": "Controls, saving and extras", "icon": "book", "group": "And more",
		"blurb": "Controls, saving, loadouts and the loot filter, Challenge Runs, and coats and trophies."},
]


static func section(id: String) -> Dictionary:
	return SECTIONS.filter(func(s): return s.id == id)[0]


# --- New players (step 450) --------------------------------------------------------------------

## [id, title, icon], in reading order.
const START_PAGES := [["fight", "Moving and fighting", "weapon"], ["alive", "Staying alive", "disk_hp"], ["gear", "Your gear", "core"],
	["stronger", "Getting stronger", "upgrade"], ["money", "Shards and gold", "bank"], ["camp", "The camp", "map"], ["where", "Where to go", "quick"]]


## The bound button for an action on the device last used, in bold.
static func key(act: String) -> String:
	return "[b]%s[/b]" % PlayerInput.short_name(act, "pad" if PlayerInput.using_pad() else "key")


## The four move keys, or the stick.
static func move_keys() -> String:
	if PlayerInput.using_pad():
		return "[b]%s[/b]" % "Left stick"
	return "[b]%s[/b]" % " ".join(["up", "left", "down", "right"].map(func(a): return PlayerInput.short_name(a, "key")))


## A signal colour's name as the player sees it: the colourblind palettes swap red, green and coral.
static func colour_word(id: String) -> String:
	var words: Array = {"telegraph": ["red", "orange", "orange", "red"], "gain": ["green", "blue", "blue", "teal"],
		"loss": ["coral", "orange", "orange", "coral"]}[id]
	return words[SignalPalette.mode()]


static func start_body(id: String) -> String:
	match id:
		"fight":
			return B.p("%s to move, %s to jump." % [move_keys(), key("jump")]) \
				+ B.p("%s strikes. Keep pressing for a combo; its last blow is the strongest. Hold it, then let go, for a charged blow." % key("attack")) \
				+ B.p("%s casts your first spell and %s your second. Both spend MP." % [key("spell"), key("spell_swap")]) \
				+ B.p("%s swaps between the weapons you mark as favourites." % key("weapon_swap"))
		"alive":
			var red := colour_word("telegraph")
			return B.p("Hold %s to guard: most blows do only %s damage. Press it just as a blow lands to parry and take none." % [key("block"), B.pct(Tuning.GUARD_DAMAGE_MULT)]) \
				+ B.p("[b]%s on the ground goes through a held guard.[/b] Get out before it fills, or parry as a white ring closes on your feet. Blue is safe or friendly." % red.capitalize()) \
				+ B.p("%s uses the disk you have picked. HP Disks heal you, and the Disk Shop sells more." % key("disk"))
		"gear":
			return B.p("You wear a weapon, a core and a board. A core takes the hits; a board adjusts your stats.") \
				+ B.p("Colour and pips show [b]rarity[/b], from Common (1) to Mythic (5). The Greek letter is the [b]grade[/b], from %s up to %s." % [Enums.GRADE_NAMES[0], Enums.GRADE_NAMES[-1]]) \
				+ B.p("Next to a new piece, %s numbers are better than what you wear and %s ones are worse; + and − show which way they move." % [colour_word("gain"), colour_word("loss")]) \
				+ B.p("%s opens the menu. Change gear under Equipment." % key("menu"))
		"stronger":
			return B.p("Kills give XP, and each level raises every stat.") \
				+ B.p("Hitting things with a weapon raises your [b]tech[/b] with its type. More tech means harder hits and better grades you can use, so stick with a type you like.") \
				+ B.p("At the Evolution Shrine you can become a new form once you meet its needs. [b]Evolving is for good[/b], so look at both paths first.")
		"money":
			return B.p("[b]Gold[/b] pays at the shops and the Forge. Sell spare gear for more.") \
				+ B.p("[b]Shards[/b] make you stronger: spend them at the Shardkeeper on your passive tree and chips.") \
				+ B.p("If you are knocked out you lose %s of the shards you carry, and wake at a shrine or in camp. Shards banked at the Shardkeeper are safe. So is your gear." % B.pct(Tuning.KO_SHARD_LOSS))
		"camp":
			return B.p("Nothing attacks you here. %s talks and uses." % key("interact")) \
				+ B.table(["Who", "What for"], [
					["Realm Portal", "travel"], ["Shardkeeper", "bank, tree, goals"], ["Forge", "improve gear"],
					["Evolution Shrine", "new form"], ["Arms Dealer", "weapons"], ["Armory", "armor"],
					["Chip Shop", "chips for gear"], ["Disk Shop", "healing disks"], ["Curio Trader", "rarer gear"]]) \
				+ B.p("The other devices can wait until you have cleared a dungeon.")
		"where":
			return B.p("1. Take the Realm Portal to [b]%s[/b]." % SaltmereFlats.NAME) \
				+ B.p("2. Cross it to the Gate at the far end.") \
				+ B.p("3. Touch the waystone there and win the siege. The Gate opens, and the portal can bring you straight back to it.") \
				+ B.p("4. Go into the [b]%s[/b] and beat its boss." % DrownedSpire.NAME) \
				+ B.p("The goal line on your screen shows something to aim for. Claim finished goals at the Shardkeeper. %s opens the map." % key("map"))
	return ""


# --- Stats -------------------------------------------------------------------------------------

## Every stat topic: the id is the short name the menus use (StatHelp), plus the derived ones.
const STAT_IDS := ["ATK", "HP", "MP", "STR", "DEF", "SPI", "WIS", "SPD", "CRIT", "CRIT DMG", "LEECH", "DODGE", "BLOCK", "STUN", "RES", "TECH"]
const STAT_TITLES := {
	"ATK": "ATK: weapon attack", "HP": "HP: hit points", "MP": "MP: magic points", "STR": "STR: strength",
	"DEF": "DEF: defense", "SPI": "SPI: spirit", "WIS": "WIS: wisdom", "SPD": "SPD: speed",
	"CRIT": "CRIT: critical chance", "CRIT DMG": "CRIT DMG: multiplier", "LEECH": "LEECH: life steal",
	"DODGE": "DODGE: passive dodge", "BLOCK": "BLOCK: auto-block", "STUN": "STUN: stagger chance",
	"RES": "RES: resistance", "TECH": "TECH: weapon skill",
}
const STAT_ICONS := {"ATK": "weapon", "HP": "core", "MP": "cast", "STR": "blunt", "DEF": "core", "SPI": "relic", "WIS": "cast",
	"SPD": "quick", "CRIT": "shot", "CRIT DMG": "shot", "LEECH": "st_bleed", "DODGE": "quick", "BLOCK": "core",
	"STUN": "st_shock", "RES": "relic", "TECH": "upgrade"}
## Step 353 (C1): the one-line "what it does" for the stats table, where StatHelp has none of its own.
const STAT_LINES := {
	"CRIT": "Chance that a hit lands as a critical hit.",
	"CRIT DMG": "How many times a critical hit multiplies the damage.",
	"BLOCK": "Chance an enemy blow is blocked by itself, for a share of its damage. More SPD than the enemy raises it.",
}


## The short line for a stat in the Stats table.
static func stat_line(id: String) -> String:
	return STAT_LINES.get(id, StatHelp.what(id))


## What a stat does and the rule behind it, from the real constants. No worked example here:
## Compendium adds that from your numbers.
static func stat_body(id: String) -> String:
	var out := B.p(stat_line(id))
	match id:
		"ATK":
			out += B.h("The rule")
			out += B.formula("ATK = grade base × family × melee bonus × item roll × Prime × %s" % B.pct(Tuning.WEAPON_DAMAGE_MULT))
			out += B.p("The melee bonus is %s (ranged weapons have none). The item roll comes from rarity. The last factor is the global weapon damage setting. Prime adds %s and then %s per upgrade level." % [
				B.mult(Tuning.MELEE_ATK_BONUS), "+" + B.pct(Tuning.PRIME_ATK_BONUS), "+" + B.pct(Tuning.PRIME_ATK_PER_LEVEL)])
			out += REF
			var rows := []
			for g in Tuning.GRADE_BASE_ATK.size():
				rows.append([Enums.GRADE_NAMES[g], str(Tuning.GRADE_BASE_ATK[g]), str(Tuning.GRADE_TECH_REQ[g]),
					B.mult(Tuning.ARMOR_GRADE_MULT[g]), B.mult(Tuning.ARMOR_RES_MULT[g]), "+" + B.pct(Tuning.ARMOR_HASTE[g])])
			out += B.h("Grades")
			out += B.table(["Grade", "Base ATK", "Tech to equip", "Armor stats", "Armor res", "Scout haste"], rows)
			var rr := []
			for r in Enums.Rarity.values():
				rr.append([Enums.RARITY_NAMES[r], "%s to %s" % [B.mult(Tuning.STAT_ROLL[r][0]), B.mult(Tuning.STAT_ROLL[r][1])],
					str(Tuning.CHIP_SLOTS[r][0]) + "–" + str(Tuning.CHIP_SLOTS[r][1]), str(Tuning.AFFIX_COUNT[r])])
			out += B.h("Rarity")
			out += B.table(["Rarity", "Item roll", "Chip slots", "Affixes"], rr)
		"HP":
			out += B.h("The rule")
			out += B.p("You fall at 0. A knock-out costs %s of the shards you carry (banked shards are safe), and you wake at the last shrine you used, or in camp." % B.pct(Tuning.KO_SHARD_LOSS))
			out += B.p("Raise it with levels, armor and the passive trees (HP nodes at the Shardkeeper)." )
		"MP":
			out += B.h("The rule")
			out += B.p("Spells spend MP. It refills by %s of your maximum every second once you have gone %s without being hit, or at once from an MP Disk. Every weapon hit you land gives some back too, the same for quick and slow weapons." % [
				B.pct(Tuning.MP_REGEN_PER_SEC), B.secs(Tuning.MP_REGEN_DELAY)])
		"STR":
			out += B.h("The rule")
			out += B.formula("hit = (weapon ATK + STR) × tech × move × defense × element")
			out += B.p("STR is added to the weapon's ATK before everything else, point for point. It is the stat that makes every weapon hit, melee or ranged, stronger. Power chips do not add STR: they raise the whole hit by a share. A casting weapon uses WIS instead.")
		"DEF":
			out += B.h("The rule")
			out += B.formula("damage taken × %d / (%d + DEF)" % [int(Tuning.DEF_K), int(Tuning.DEF_K)])
			out += REF
			var rows := []
			for d in [0, 50, 100, 200, 400]:
				rows.append(["DEF %d" % d, "takes " + B.pct(DamageCalc.mitigation(d)), "blocks " + B.pct(1.0 - DamageCalc.mitigation(d))])
			out += B.table(["Defense", "Damage taken", "Blocked"], rows)
			out += B.p("Defense works on blows and shots. Telegraphed specials and spells are cut by Spirit instead. Enemies' defense cuts your weapon the same way.")
		"SPI":
			out += B.h("The rule")
			out += B.formula("damage taken × %d / (%d + SPI)" % [int(Tuning.DEF_K), int(Tuning.DEF_K)])
			out += B.p("Same curve as Defense, but it applies to the red-telegraphed specials and to spells. Boss specials and enemy casters mostly use it, so a high Spirit is how you survive what Defense cannot stop. Spirit does not touch MP.")
		"WIS":
			out += B.h("The rule")
			out += B.formula("spell hit = (WIS + weapon ATK) × spell power × cast tech × Spirit × element")
			out += B.formula("Minor Mend heals (%d + WIS × %s + %s of max HP) × cast tech, every %d s" % [int(Tuning.SPELL_MEND_POWER), str(Tuning.SPELL_MEND_WIS), B.pct(Tuning.SPELL_MEND_HP), int(Tuning.SPELL_MEND_COOLDOWN)])
			out += B.p("Spells ignore Defense and cannot be auto-blocked; they are cut by the target's Spirit and resistance. Focus chips raise spell damage and healing by a share.")
		"SPD":
			out += B.h("The rule")
			out += B.formula("run speed × (1 + SPD / 1000)")
			out += B.formula("swing time ÷ (1 + SPD / 2000)")
			out += B.formula("auto-block = your SPD / (your SPD + 2 × attacker SPD), %s to %s" % [B.pct(Tuning.BLOCK_MIN), B.pct(Tuning.BLOCK_MAX)])
			out += B.p("Weapons also carry a built-in speed bonus by weight: light %s, medium %s, heavy %s. It speeds swings fully and running by %s of that. It never changes the SPD number." % [
				"+" + B.pct(Tuning.archetype_spd("Rapier")), "+" + B.pct(Tuning.archetype_spd("Longblade")), "+" + B.pct(Tuning.archetype_spd("Greatblade")), B.pct(Tuning.ARCHETYPE_MOVE_SHARE)])
		"CRIT":
			out += B.h("The rule")
			out += B.formula("crit chance = weapon's own chance + Keen chips + affixes")
			out += B.p("The base for a weapon with none of its own is %s. A critical hit multiplies the damage once (see CRIT DMG). A blocked hit cannot crit." % B.pct(Tuning.CRIT_CHANCE_BASE))
		"CRIT DMG":
			out += B.h("The rule")
			out += B.formula("crit damage = hit × weapon multiplier")
			out += B.p("Each weapon family has its own multiplier (%s on the quickest up to %s on the heaviest; the Weapons pages list each). A Prime weapon at +6 adds %s." % [
				B.mult(SliceContent.weapon("Talons").crit_mult), B.mult(SliceContent.weapon("Warhammer").crit_mult), "+" + B.pct(Tuning.PRIME_CRIT_DMG)])
		"LEECH":
			out += B.h("The rule")
			out += B.formula("heal = damage dealt × leech share")
			out += B.p("Leech chips give %s / %s / %s / %s of the damage your weapon deals back to you. It heals on every landing hit, including crits." % [
				B.pct(Tuning.CHIP_VALUES.leech[0]), B.pct(Tuning.CHIP_VALUES.leech[1]), B.pct(Tuning.CHIP_VALUES.leech[2]), B.pct(Tuning.CHIP_VALUES.leech[3])])
		"DODGE":
			out += B.h("The rule")
			out += B.p("There is no dodge button. Some weapons give you a passive chance for a hit to miss you outright:")
			out += B.table(["Weapon", "Chance"], [
				["Light weapons (Twinblades, Thin Axe, Handcannon, Gauntlets, Talons)", B.pct(Tuning.LIGHT_DODGE)],
				["Rapier", "%s at Alpha, +%s per grade" % [B.pct(Tuning.RAPIER_DODGE_BASE), B.pct(Tuning.RAPIER_DODGE_PER_GRADE)]]])
			out += B.p("The weapon in your hand sets it; swapping weapons changes it at once.")
		"BLOCK":
			out += B.h("The rule")
			out += B.formula("block chance = your SPD / (your SPD + 2 × attacker SPD)")
			out += B.p("Clamped between %s and %s. A blocked hit does only %s of its damage, cannot crit, and still teaches you a little tech (half as much). Spells and telegraphed specials cannot be auto-blocked." % [
				B.pct(Tuning.BLOCK_MIN), B.pct(Tuning.BLOCK_MAX), B.pct(Tuning.BLOCKED_DAMAGE_MULT)])
			out += B.p("Holding the guard button is different: see Guard and parry.")
		"STUN":
			out += B.h("The rule")
			out += B.p("Some weapons (see Weapons) have a chance per unblocked hit to stagger the enemy for a moment. Finishers and charged blows stun more often (the chance scales with the blow's multiplier, up to ×2). Elites and Super Elites are stunned %s as often, bosses never, and nothing can be stunned again for %s after a stun wears off." % [
				B.pct(Tuning.STUN_ELITE_MULT), B.secs(Tuning.STUN_GUARD)])
		"RES":
			out += B.h("The rule")
			out += B.formula("damage × %d / (%d + RES)" % [int(Tuning.RES_K), int(Tuning.RES_K)])
			out += REF
			var rows := []
			for r in [-200, -100, 0, 100, 200, 400]:
				rows.append(["RES %+d" % r, B.res_word(r)])
			out += B.table(["Resistance", "Damage"], rows)
			out += B.p("Resistance is per element: Fire, Water, Thunder, Dark and Ground. It cuts the damage of that element and shortens the matching status (Fire: Burn, Water: Chill and Numb, Thunder: Shock, Dark: Poison, Ground: Bind) the same way, within %s and %s of its normal time. It never drops below %d (double damage)." % [
				B.mult(Tuning.STATUS_RES_MIN), B.mult(Tuning.STATUS_RES_MAX), int(Tuning.RES_FLOOR)])
		"TECH":
			out += B.h("The rule")
			out += B.formula("hit × (1 + TECH / %d)" % int(Tuning.TECH_DIVISOR))
			out += B.p("Tech is a separate number for each weapon type. It grows by %s per hit you land, times: %s with a weapon your creature specialises in, a falling curve as the number rises, your level band, the enemy's level against yours, and the weapon's speed (%s to %s, a Longblade being x1, so a second of swinging earns about the same with any weapon). Blocked hits teach half. It stops at %d." % [
				str(Tuning.TECH_PER_HIT), B.mult(Tuning.SPECIALTY_MULT), B.mult(Tuning.TECH_SPEED_MIN), B.mult(Tuning.TECH_SPEED_MAX), int(Tuning.TECH_CAP)])
			out += B.p("Tech also unlocks weapons: each grade needs a minimum tech in its type (see ATK, Grades).")
			out += REF
			var lv := []
			var prev := 1
			for b in Tuning.TECH_LEVEL_BANDS:
				lv.append(["Level %d–%s" % [prev, str(b[0]) if b[0] < 999 else str(Tuning.LEVEL_CAP)], B.mult(b[1])])
				prev = int(b[0]) + 1
			out += B.table(["Your level", "Tech gain"], lv)
	return out


## Step 150 (GDD 22): the reactions in words; the numbers are read from Tuning.REACTIONS.
const REACTION_TEXT := {
	&"shatter": {"what": "Chill meets Burn: ice and steam burst. A big hit on the target, and half of it to every enemy within 2.5 m. The ice cracks the target open: it is left Exposed.", "shape": "a ring of eight ice spikes"},
	&"conduct": {"what": "Shock meets Chill: the shock arcs through every Chilled enemy within 6 m, hitting each and Numbing it (bosses are hit, not Numbed).", "shape": "a zigzag bolt to each enemy it reaches"},
	&"blight": {"what": "Poison meets Burn: the poison ignites in a 3 m cloud that Burns and Poisons every enemy in it (never you).", "shape": "a swelling cloud of blobs"},
	&"sunder": {"what": "Weaken meets Exposed: the enemy staggers and is Sundered, taking +30% damage for 4 s (a boss is Sundered too, but never staggered).", "shape": "an X slammed over the body"},
	&"arc_bleed": {"what": "Shock meets Bleed: the bleed jumps to 2 enemies within 5 m.", "shape": "a curved slash to each enemy it jumps to"},
	&"overload": {"what": "Shock meets Burn: a 3 m arc blast hits the target and, for less, every enemy near it. Everything in it is left Weakened. A robot caught in it also loses a plate and short-circuits for twice as long.", "shape": "a flash ring on the ground and a bolt to each enemy it caught"},
	# Step 597: the other fifteen pairs.
	&"cauterize": {"what": "Burn meets Bleed: the wound is seared shut. All the damage both still had to deal lands at once (extra time from your gear does not count), and the target is left Weakened.", "shape": "one white-hot seam drawn shut, then steam"},
	&"slag": {"what": "Burn meets Weaken: armor runs like metal. A 3 m molten splash hits the target and, for less, every enemy near it. The target is left Exposed.", "shape": "it melts from the top down into pools that crust over"},
	&"immolate": {"what": "Burn meets Exposed: the fire finds the gap. One very big hit on the target, which is left Weakened.", "shape": "one narrow pillar of fire"},
	&"black_ice": {"what": "Chill meets Poison: the venom freezes and splinters. Poison spreads to the 3 nearest enemies within 5 m, and the target is Numbed (never a boss).", "shape": "dark crooked seams along the floor to each enemy it reaches"},
	&"frostbite": {"what": "Chill meets Bleed: the wound freezes. All the Bleed damage still to come lands at once (extra time from your gear does not count), and the target is rooted for 1.5 s (never a boss).", "shape": "ice teeth that snap shut on the legs"},
	&"deep_freeze": {"what": "Chill meets Weaken: the cold goes deep. The target and every enemy within 3 m are Numbed (never a boss).", "shape": "one low bank of frost rolling out"},
	&"brittle": {"what": "Chill meets Exposed: frozen armor cracks. A heavy hit, half as heavy again if the target is staggered or stunned. It is left Bleeding.", "shape": "one straight cut through a shell of ice; the top half slides off"},
	&"neurotoxin": {"what": "Shock meets Poison: the charge carries the venom to the nerves. The target is Blinded and can't start an attack for 1.5 s (never a boss).", "shape": "a crown of fine twitching threads round the head"},
	&"short_out": {"what": "Shock meets Weaken: its strength gives out. The target staggers for 1 s (never a boss) and is left Exposed.", "shape": "it goes dark from the head down, then smokes"},
	&"lightning_rod": {"what": "Shock meets Exposed: the bolt finds the opening. It hits the target and, for less, the 2 nearest enemies within 6 m. The target is left Weakened.", "shape": "a rod of light, a bolt to its tip and a high arch to each enemy it reaches"},
	&"septic": {"what": "Poison meets Bleed: the wound turns. All the damage both still had to deal lands at once (extra time from your gear does not count), the 2 nearest enemies within 5 m are Poisoned, and the target is left Weakened.", "shape": "two heartbeats of rot, then gobs thrown to each enemy it reaches"},
	&"wither": {"what": "Poison meets Weaken: nothing is left to fight it off. The target's Poison jumps to full stacks.", "shape": "stalks that close over it, go limp and dry up"},
	&"blister": {"what": "Poison meets Exposed: the skin blisters and bursts. A 3 m burst hits the target and, for less, every enemy near it. A robot caught in it loses a plate. The target is left Weakened.", "shape": "three clear bubbles that pop, then small ones popping outward on the floor"},
	&"exsanguinate": {"what": "Bleed meets Weaken: you drink what it can't hold. A hit that heals you for 20% of the damage it does to the target (at most 5% of your HP). The target is left Exposed.", "shape": "threads that stream from the enemy to you"},
	&"rupture": {"what": "Bleed meets Exposed: the wound tears open. A heavy hit, and the target and every enemy within 3 m Bleed.", "shape": "a low crown of blades that opens outward"},
}

# --- Statuses ----------------------------------------------------------------------------------

## What each status does in words, where it comes from and how to end it. Durations, stacks and
## strengths are read from Tuning.STATUSES by Compendium.
const STATUS_TEXT := {
	Enums.Status.BURN: {"what": "Fire eats at you: a share of the hit that lit it is dealt again every second.",
		"from": "Ember Bolt and Flare Burst, Ember-affinity enemies and their fields, lasers, steam.",
		"cure": "Cure Disk, Purge Disk or Minor Mend. A high Fire resistance shortens it."},
	Enums.Status.BLEED: {"what": "A wound that keeps costing blood: a share of the hit, every second.",
		"from": "Rend chips, Brittle and Rupture, and some enemy bites.",
		"cure": "Cure Disk, Purge Disk or Minor Mend. No resistance helps."},
	Enums.Status.POISON: {"what": "Venom ticks every second. Each stack has its own timer, so stacking keeps it going.",
		"from": "Venom-affinity enemies, spore traps, Mirebulb clouds.",
		"cure": "Cure Disk removes all stacks; Purge Disk or Minor Mend one stack. Dark resistance shortens it."},
	Enums.Status.CHILL: {"what": "Cold slows your run. At full stacks it turns into Numb.",
		"from": "Frost-affinity enemies and their fields, coolant, Torpor sigils, frost wards.",
		"cure": "Cure Disk or Purge Disk. Water resistance shortens it. Moving out of the field stops new stacks."},
	Enums.Status.NUMB: {"what": "Numbness slows every swing, shot and wind-up.",
		"from": "Full Chill, Torpor sigils, and the reactions Conduct, Black Ice and Deep Freeze.",
		"cure": "Cure Disk or Purge Disk. Water resistance shortens it."},
	Enums.Status.SHOCK: {"what": "Charge builds with each stack. At full stacks you are jolted: a short stagger, and the stacks reset.",
		"from": "Static chips, Spark Coils in the gate siege, shock puddles and other Thunder effects.",
		"cure": "Cure Disk or Purge Disk. Thunder resistance shortens it. Keep out of reach before the third stack."},
	Enums.Status.WEAKEN: {"what": "Your blows (or its blows, on an enemy) deal less.",
		"from": "Crush chips, Shade-affinity enemies and their fields, a commander's blight flask. Overload, Cauterize, Immolate, Lightning Rod, Septic and Blister leave it.",
		"cure": "Cure Disk or Purge Disk. No resistance helps; it also wears off by itself."},
	Enums.Status.EXPOSED: {"what": "You take extra damage from everything while it lasts.",
		"from": "Mark chips, a counterburst (your third parry in a row), an enemy caught out while it waits for its turn, and a shell torn off with the Starhook. Shatter, Slag, Short Out and Exsanguinate leave it.",
		"cure": "Cure Disk or Purge Disk. No resistance helps; avoid blows until it ends."},
	Enums.Status.BIND: {"what": "You cannot move, though you can still swing and cast.",
		"from": "A pack's pinning play (Mirebulb and friends), grasping roots and snares. On an enemy, the Frostbite reaction.",
		"cure": "It is short. Ground resistance shortens it, and disks end it."},
	Enums.Status.BLIND: {"what": "Sight lost for a moment: it starts no new attack and stumbles at a slower pace.",
		"from": "The Sunlens' beam on an enemy (no damage), and the Neurotoxin reaction.",
		"cure": "It is short and wears off by itself."},
	Enums.Status.RALLIED: {"what": "An enemy buff: faster swings and faster movement.",
		"from": "A commander's rally horn and war banner.",
		"cure": "Cannot be cured. Break the banner (hit it) to end the field, or kill the commander."},
	Enums.Status.FORTIFIED: {"what": "An enemy buff: it takes less damage.",
		"from": "A commander's war banner field.",
		"cure": "Cannot be cured. Break the banner to end it."},
	Enums.Status.HASTENED: {"what": "A buff: faster movement.",
		"from": "The Swift Stream in the field; Hasted elite traits.",
		"cure": "It wears off by itself. Disks never remove a buff."},
	Enums.Status.SUNDERED: {"what": "Its guard is broken open: it takes +30% damage from everything. Stacks with Exposed.",
		"from": "Only your Sunder reaction (Weaken meets Exposed). Bosses are Sundered too.",
		"cure": "It wears off by itself after a few seconds."},
	Enums.Status.HUSH: {"what": "The dark of the Lantern Deep. Each stack drains a share of your HP every second.",
		"from": "Standing outside the light down there for more than two seconds.",
		"cure": "Any light: the Glimmerwick's lamp, a waylamp, a glowseed, the lampstead. Marrow's Hush ward slows it. Dark resistance softens the drain."},
}

# --- Elements, weapon types ----------------------------------------------------------------------

const ELEMENT_TEXT := {
	Enums.Element.NEUTRAL: "No element. Nothing resists it, nothing is weak to it. Most weapons hit with this.",
	Enums.Element.FIRE: "Burns. The Burner and Ember Bolt are Fire; Cindrel resists it strongly. Its status is Burn.",
	Enums.Element.WATER: "Cold and wet. Frost-affinity enemies hit with it. Its statuses are Chill and Numb.",
	Enums.Element.THUNDER: "Fast and jolting. Stormwings dive with it. Its status is Shock.",
	Enums.Element.DARK: "Rot and shadow. Venom and Shade enemies hit with it. Its status is Poison.",
	Enums.Element.GROUND: "Rock and weight. Rustcarapace bursts and Mender pulses are Ground. Its status is Bind.",
}

const TYPE_TEXT := {
	Enums.WeaponType.SLASH: "Edged weapons. Long reach arcs, quick strings. The finisher sends a crescent wave.",
	Enums.WeaponType.PIERCE: "Thrusting weapons. Hit a straight line, longest reach. The finisher runs a spike down the line.",
	Enums.WeaponType.BLUNT: "Axes. Heavy and with a chance to stagger. The finisher quakes the ground.",
	Enums.WeaponType.CRUSH: "Hammers and maces. The head lands ahead of you and everything around it is hit. The finisher quakes the ground.",
	Enums.WeaponType.SHOT: "Guns. Every third shot is a special round by family. Hold the aim button to strafe and aim.",
	Enums.WeaponType.BLAST: "Shells and flame. Round bursts on contact, hitting everything in its radius.",
	Enums.WeaponType.FORCE: "Fists and claws. Fastest combos, short reach. The finisher is a pressure cone.",
	Enums.WeaponType.CAST: "Spells, and the blows of staves and wands. Both use WIS and Cast tech, and meet SPI instead of Defense. Spells cost MP; the blows win it back.",
}

# --- Weapon families ---------------------------------------------------------------------------

## Per family: how it plays, its finisher in words, and the special every third shot (guns).
const FAMILY_TEXT := {
	"Longblade": {"play": "The all-rounder sword. A four-hit string that ends in a crescent wave.", "finisher": "Crescent wave"},
	"Twinblades": {"play": "Two fast blades and a six-hit string. Low damage per hit, high crit chance, light enough to dodge.", "finisher": "Crescent wave"},
	"Greatblade": {"play": "A slow three-hit blow that sweeps a wide arc. The biggest crit multiplier of the blades.", "finisher": "A larger crescent wave"},
	"Spear": {"play": "Long reach, hits everything in a line.", "finisher": "A spike down the line"},
	"Rapier": {"play": "Quick lunges, high crit chance. Passive dodge that grows with its grade.", "finisher": "A spike down the line"},
	"Lance": {"play": "A heavy thrust that skewers: each enemy past the first on the line takes more. Staggers sometimes.", "finisher": "A spike down the line"},
	"Double-Head Axe": {"play": "A three-hit chop that staggers.", "finisher": "A ground quake"},
	"Honed Axe": {"play": "A sharp axe with a high crit chance that makes enemies bleed.", "finisher": "A ground quake"},
	"Thin Axe": {"play": "A light, quick axe with extra reach. A small chance to stagger.", "finisher": "Crescent wave"},
	"Warhammer": {"play": "The slowest, heaviest swing and the best stagger. The head lands ahead of you.", "finisher": "A ground quake and an aftershock where the head fell"},
	"Mace": {"play": "A medium hammer: a four-hit string, a steady stagger.", "finisher": "A ground quake"},
	"Flail": {"play": "A hammer with long reach.", "finisher": "A ground quake"},
	"Handcannon": {"play": "A quick pistol, light enough to dodge. Its hits push normal enemies back.", "finisher": "Every 3rd shot ricochets to the nearest other enemies"},
	"Rifle": {"play": "Slow, long range. Rounds run through everything in the line, and a shot on an enemy winding up a blow always crits.", "finisher": "Every 3rd shot is a heavier round"},
	"Scattergun": {"play": "Five pellets at short range.", "finisher": "Every 3rd shot is a double load, spread wider"},
	"Launcher": {"play": "A rocket that bursts wide on contact; a foe it kills may blow apart in shrapnel.", "finisher": "Every 3rd shell bursts, then throws three bomblets"},
	"Lobber": {"play": "A lobbed shell that lands on the point you aim at.", "finisher": "Every 3rd shell leaves a second, wider burst"},
	"Burner": {"play": "A short-range flame that burns what it hits. Its hits are scaled down to balance the burn.", "finisher": "Every 3rd shot leaves burning ground"},
	"Gauntlets": {"play": "A five-hit flurry of punches. Light and quick.", "finisher": "A pressure cone"},
	"Talons": {"play": "The fastest string of all, seven quick hits that make enemies bleed.", "finisher": "A pressure cone"},
	"Breakers": {"play": "Heavy knuckle plates with a strong stagger.", "finisher": "A pressure cone"},
	"Staff": {"play": "Slow two-handed sweeps that use your WIS and make your spells hit harder and crit as often as it does. Hold the attack until it is charged and it casts your first spell charged; press the other spell's button while you hold to charge that one.", "finisher": "A burst all round you"},
	"Wand": {"play": "Quick star bolts at one target, up to 8 m away, that use your WIS and make your spells hit harder and crit as often as it does. A charged hold throws five bolts at once, shared among everyone in front of you.", "finisher": "A big star that gives you back some MP when it lands"},
}

# --- Enemies ------------------------------------------------------------------------------------

## What a kind does while it waits for its turn to attack (KindJob, step 580), and how to spoil that.
const WAITING_TEXT := {
	"Gristlehop": "Dares you: hops in, thumps the ground, hops off. Hit it before it goes. Keep your back to it and it nips (red circle, a light blow).",
	"Rustcarapace": "Digs its shell in: your shots stop at it, so friends behind it are covered. Hit it from behind.",
	"Mirebulb": "Plants a bud by a friend. Ripe, it wraps that friend in petals that soak up one blow. Pop the bud first: everyone near it is caught out.",
	"Stormwing": "Beats a wind down a white lane that pushes you. Step out, or guard into it and the wind throws the Stormwing back.",
	"Hexlantern": "Draws the ember from where a friend fell into a ward for its most hurt friend. Hit it, or stand on the spot.",
	"Siltmaw": "Rings you with its fin showing and leaves soft mud that slows you. Strike the fin or land a jump on it.",
	"Reedlash": "Shakes thorns down on its blind side. They prick and slow you: jump them, or clear them with one blow.",
	"Brinecrab Sentinel": "Leans on you behind its claw. Guard and hold for half a second: it slips, its front wide open.",
	"Gullrake": "Steals a loose shard or coin. Hit it and it drops what it took; left alone it lets go by itself.",
	"Tidepot": "Tips out a puddle that puts out Burn on its friends. Hit it while it tips, or Shock them in the water: it counts one extra.",
	"Gloomtoad": "Takes a small friend in its mouth and spits it over your head. Hit it while its cheeks are full: both are caught out.",
	"Leechling": "Nurses a hurt bigger friend. Any blow on that friend knocks it off.",
	"Rootstalker": "Drags a friend you stunned away from you with a root. Cut the root and it is pulled up.",
	"Sporewing": "The Stormwing's wind, and it moves poison clouds along. Guard into it to send them back.",
	"Hollowstump": "Tips out sap that slows everyone who crosses it. Burn an enemy in the sap and it goes up under all of them.",
	"Sentry": "Sweeps a pale beam. Held on you for 1.5 s, it hurries the pack for 3 s. Step out, or keep an enemy between you.",
	"Bulwark": "Drives its shield into the floor as cover from your shots and stands open beside it. Three blows knock the slab over.",
	"Voltoad": "Spits a charged friend at you: a red circle, a light blow and sparks for 3 s. Hit the full cheeks and both are stunned longer.",
	"Splicerling": "Welds a plate back on a robot, or nurses anything else. Hit the robot during the weld and it loses another plate.",
	"Cablestalker": "Drags a stunned friend away on a cable and wakes it sooner. Cut the cable.",
	"Skyrake": "Steals like the Gullrake and passes it on once. Hit the one that has it; during the pass both are caught out.",
	"Starmote": "Circles a hurt friend and heals it. Kill it there and its flare catches the friend out.",
	"Aurorawing": "Its wind stays as a stream of light: run along it and you are faster too, against it slower. Guard into the gust to throw it back.",
	"Starshell Sentinel": "Leans on you behind its shell, which still turns shots. Guard and hold for half a second and it slips.",
	"Prism Sentry": "The Sentry's beam, carried on by sun mirrors.",
	"Comet Toad": "Spits a friend high up: it comes down in the red circle, a light blow. Hit the full cheeks, or step out of the circle.",
	"Voidstalker": "Trades places with a friend you stunned and arrives beside you, open for a moment. Cut the seam of light and nothing moves.",
	"Cloudmaw": "Leaves puffs of cloud: a jump off one goes half as high again. Strike the fin.",
	"Dawn Lion": "Stares you down and creeps in when you look away; close enough, it swats (red circle, a light blow). Face it for 1.2 s and it backs down.",
	"Tidemoth": "Spreads a pale ring where every shot flies at half speed, yours too. Fight inside it, or hit the moth while it turns.",
	"Starstag": "Sets a faint star beside you. Break it within 5 s and the stag is caught out; left alone, its next constellation has one star more.",
}

## Per kind: what it is, its special in words, the tell to watch, and how to answer it. Weak or
## strong elements are read from the kind's element and the affinity table, not written here.
const ENEMY_TEXT := {
	"Gristlehop": {"what": "A hopping skirmisher: darts in, bites twice, hops back and circles.",
		"special": "Pounce: a relayed leap, pack mates follow one after another.",
		"tell": "It crouches and a red mark shows where it will land.",
		"answer": "Step out of the mark. Kill one before the relay starts."},
	"Rustcarapace": {"what": "A shelled brute that plods straight at you and turns slowly.",
		"special": "Roll: it curls up and rolls down a line, ricochets off a wall once and may end in a stomp ring. Its shell bursts when it dies.",
		"tell": "It rears and a red line shows the roll. After death the shell swells with a red ring.",
		"answer": "Sidestep the line. Get round its flank. Step away from the corpse before the ring fills."},
	"Mirebulb": {"what": "A caster that roots itself at mid range and lobs bolts; it puffs you away when you close in.",
		"special": "Bulbs: a line, a ring with one gap, or a trail chasing you.",
		"tell": "The bulbs glow red where they will burst.",
		"answer": "Walk the gap in the ring; keep moving on the trail. Close in to hit it."},
	"Stormwing": {"what": "A flyer that circles you and dives.",
		"special": "Dive: it rears and dives down a line. Two together dive from different sides and cross.",
		"tell": "It rears up with a red line toward you.",
		"answer": "Move off the line as it rears. It is fragile: one clean hit finishes most."},
	"Hexlantern": {"what": "A support that hides behind its allies and blinks away when you reach it.",
		"special": "Ward: a barrier on an ally, or a tether that shares damage between two.",
		"tell": "A purple glow and a beam.",
		"answer": "Cut the tether's line of sight, or kill one of the pair. Break the barrier fast."},
	"Warden": {"what": "A commander's bodyguard: while it lives the commander takes no damage.",
		"special": "None. It keeps behind its commander and blinks away.",
		"tell": "A gold beam links it to the commander.",
		"answer": "Kill it first; the commander staggers."},
	"Mender": {"what": "A healer that pulses a healing ring over nearby enemies.",
		"special": "None, but its pulse heals every few seconds. Hitting it makes it skip its next pulse.",
		"tell": "A green ring at its feet.",
		"answer": "Kill it first, or keep hitting it."},
	"Warcaller": {"what": "A commander: it leads a squad, calls orders and plants banners.",
		"special": "Banner, Torpor sigil or blight flask, by turns. When hurt it blows a rally horn once.",
		"tell": "A gold flash, then a banner or sigil lands.",
		"answer": "Break the banner with melee hits. Kill the Warden underling, then the commander: the whole squad staggers."},
	"Siltmaw": {"what": "An emerger: it travels underground as a ripple, bursts up under you and sinks again.",
		"special": "Surface: a red circle fills under you and it bursts up.",
		"tell": "A ripple closes on you; then the circle fills.",
		"answer": "Leave the circle. It cannot be hit while under the ground: punish it when it climbs out."},
	"Reedlash": {"what": "A rooted reed that never moves.",
		"special": "Lash: a cone in front of it, and thorn fans.",
		"tell": "The reeds draw back and a red cone shows.",
		"answer": "Stay out of its front cone. Approach from the side."},
	"Brinecrab Sentinel": {"what": "A guard brute. Its big front claw blocks blows from the front.",
		"special": "Slam: a heavy claw that can be parried and leaves the claw stuck.",
		"tell": "The claw rises with a red circle.",
		"answer": "Go round its flank; blows to the front are blocked. Parry the slam, then hit it."},
	"Gullrake": {"what": "A swarm flyer in flocks that rake down one at a time.",
		"special": "Rake: one peels off and strikes down a line.",
		"tell": "One bird folds its wings with a red line.",
		"answer": "Step off the line; the flock is weak. Hit what comes down."},
	"Tidepot": {"what": "A hermit in an urn that waits among real urns. It drops what a chest would.",
		"special": "Jet: a water jet down a line. It clams up when pressed.",
		"tell": "The lid snaps open and a red line shows the jet.",
		"answer": "Sidestep the line. When it clams up, wait: it bursts out in a splash ring."},
	"Sporewing": {"what": "A fungal flyer, evolved from the Stormwing. It circles you and sows spores.",
		"special": "Spore dive: its dive drops a row of spore bombs that bloom into poison clouds. Now and then it shakes a spore rain round you.",
		"tell": "It rears with a red line; each bomb lands as a red circle before it blooms.",
		"answer": "Leave the line, then the circles. Two crossing make an X of clouds: step out of the middle."},
	"Hollowstump": {"what": "A grub in a rotten stump, evolved from the Tidepot. It waits among real stumps.",
		"special": "Poison spit down a line; a root lane that binds. Pressed, roots burst round it.",
		"tell": "A red line for the spit or the lane; a red ring round it before the roots burst.",
		"answer": "Sidestep the lines. When the ring fills, step out or finish it first: the roots hold you."},
	"Gloomtoad": {"what": "A warty swamp toad the size of a boulder. It leaps, flops and drags you in.",
		"special": "Leap: it flops onto a marked shadow and leaves a toxic pool. Tongue: it drags you in from range, then slams.",
		"tell": "A red shadow fills where it will land; a red lane for the tongue, then a red circle at its feet.",
		"answer": "Leave the shadow, stay out of the pool. Step out of the lane; if you are dragged in, parry the slam."},
	"Sentry": {"what": "A bolted security turret from the Aetherworks. It never moves, and it sees a lot.",
		"special": "Lock: a thin red sight line tracks you, then freezes and fires a heavy shot down a red lane. If it spots you first it raises the alarm.",
		"tell": "A red sight line follows you, then stops; a red lane fills for about a second with a rising tone.",
		"answer": "Break the line by moving round it, then step out of the lane before the shot. Its plates only cover the front: hit it from behind."},
	"Overseer": {"what": "A hovering command drone that runs a lab warband. Kill it first: while it lives, wrecked robots near it stand up again.",
		"special": "Orders for its squad; Lockdown: four laser posts rise round its squad and join with beams for six seconds. Focus: it marks you, so you are Exposed and its shooters fire at you.",
		"tell": "A red ring on the floor where the posts will rise; a thin red line from the drone to you before the mark. Its cast pose is held.",
		"answer": "Break a post with two blows to open a beam, or stay out of the ring. Scrap wrecks (a blow on the core) before it reboots them, and get to the Overseer: it dies fast and its squad breaks."},
	"Guard Drone": {"what": "A small shield drone that hovers behind an Overseer. While it lives, nothing hurts the Overseer.",
		"special": "Shields the Overseer; blinks away when reached; fires a slow low bolt.",
		"tell": "A gold link beam to the Overseer and a shield mark over it.",
		"answer": "Kill it first; it is soft and flees when its Overseer falls."},
	"Repair Drone": {"what": "A small repair drone that follows an Overseer and mends everything near it.",
		"special": "A healing ring every few seconds; it heals half as much once its Overseer is gone.",
		"tell": "It lifts its arm just before each ring.",
		"answer": "Kill it before the fight drags on."},
	"Bulwark": {"what": "A loader mech with a slab shield and four bolted plates. It also stands, switched off, in the lab's racks.",
		"special": "Ground-pound: a red ring round it, then it is left open. Charge: a red lane, a run down it, and stuck if a wall ends it.",
		"tell": "A red ring or a red lane fills while it rears up or braces.",
		"answer": "Go round the shield. Leave the ring or step out of the lane; after a pound or a wall-stuck charge its shield and plates are down: hit it then."},
	"Brood Frog": {"what": "A small toad the Gloam Matriarch calls out of the water's edge. It hops in, bites for a little and slows you.",
		"special": "Slow: each bite that lands slows your movement for two seconds.",
		"tell": "A short crouch before the bite.",
		"answer": "Guard or step back from the crouch and cut them down quickly; they pay nothing. Do not let them pile up while you fight the Matriarch."},
	"Leechling": {"what": "A small swamp leech that hatches from egg clusters. It hops onto you and drains.",
		"special": "Latch: it hops at the circle where you stand and clings on, draining, until you attack.",
		"tell": "A small red circle and a coil before the hop.",
		"answer": "Step out of the circle or guard. Latched ones fall off after about three of your attacks. Smash egg clusters before they hatch."},
	"Rootstalker": {"what": "A hunched tangle of roots that runs under the ground as a root ridge and snares your feet.",
		"special": "Grab: roots tear up where you stand and Bind you for a moment, then it climbs out beside you and its pack piles in.",
		"tell": "A root ridge running under the ground, then a red ring closing round your feet.",
		"answer": "Step out of the ring before it closes. It stands open as it climbs out: punish it before it sinks."},
	"Voltoad": {"what": "A charged toad, evolved from the Gloomtoad in the Aetherworks' specimen pens. Its flop leaves a puddle that shocks.",
		"special": "Leap and belly-flop that leaves a shock puddle; a tongue that conducts (two Shock stacks if you stand in a puddle when it lands); now and then a charged croak that arcs between every puddle.",
		"tell": "A crouch over a red shadow; a red lane for the tongue; red lines joining the puddles for the croak.",
		"answer": "Fight out of the puddles and away from the lines between them. Burn hurts it half again as much."},
	"Splicerling": {"what": "A spliced leech that hatches from cracked specimen tanks in packs. It drains your MP as well as your health.",
		"special": "Hops onto you and clamps on; latched, it drains MP and makes you conductive: every Shock stack you take counts one more.",
		"tell": "A coil, then a red circle where it will land.",
		"answer": "Shake them off with a few swings, and smash a cracked tank before it drains. Burn hurts them half again as much."},
	"Cablestalker": {"what": "A cable-bodied stalker, evolved from the Rootstalker. It runs the floor's conduits as a sparking line.",
		"special": "Cable snare: a red ring closes round your feet, Binds you, then the cable drags you a few metres toward a laser's line or its pack.",
		"tell": "A sparking line running along the floor, then a red ring round your feet.",
		"answer": "Step out of the ring. The drag always stops short of a live laser, but not short of the pack."},
	"Bogmarshal": {"what": "A mud-caked commander, evolved from the Warcaller. It leads a squad and sows spores.",
		"special": "Spore field instead of a banner; Torpor sigil; now and then a Burrow order: its squad sinks into the mud and surfaces in a ring round you.",
		"tell": "It slams its staff into the ground; mud ripples and red circles mark every spot where someone will come up.",
		"answer": "Step through the open side of the ring before the circles fill, or fight at the gap. Kill the commander and the squad staggers."},
	"Cloudmaw": {"what": "A pale emerger that swims in the cloud sea under the isles, evolved from the Siltmaw. It surfaces to bite, then sinks again.",
		"special": "Breach: a shadow grows under you, then it bursts up there. Stand near an isle's edge and the shadow is bigger and pulled toward the rim. It hurts but never shoves you.",
		"tell": "A red shadow fills on the ground for a full second while a ripple runs in.",
		"answer": "Step out of the shadow, and keep a few steps back from the edges. After a breach it is open for a moment: hit it then."},
	"Starshell Sentinel": {"what": "A guard in star-glass armour, evolved from the Brinecrab Sentinel. Its claw blocks blows from the front and its shell throws shots back.",
		"special": "The shell reflects every shot from any side (spells get through). The Starhook's pull tears the shell off: it is Exposed and open for 4 seconds, then the shell grows back. Its slam and scuttle are as the Brinecrab's.",
		"tell": "The claw lifts over a red circle for the slam; a pale sheen shows the shell is on.",
		"answer": "Hook the shell off, then strike while it is bare. Without the hook, go round the claw and use melee or spells."},
	"Skyrake": {"what": "A diving flyer in flocks, evolved from the Gullrake. It climbs, marks a red line on the ground, then dives down it.",
		"special": "On Hard and up a second Skyrake dives down a line that crosses the first one's, at the same moment.",
		"tell": "A held climb and a long red line on the ground; two lines cross on Hard.",
		"answer": "Step out of every line: the square between the arms of a cross is the safe place. Hit the one that lands."},
	"Aurorawing": {"what": "A pale sky flyer with a halo, evolved from the Sporewing. It circles you and spits, and now and then draws curtains of light across the arena.",
		"special": "Aurora curtains: two walls of light stand either side of your lane (a third on Hard) and last a few seconds. Touching one Chills you and costs health. Its dive is a straight lance.",
		"tell": "It climbs and sweeps its wings; red lines fill on the ground where each curtain will stand.",
		"answer": "Stay in your lane until the lines have filled, then move along it, not across. Kill it or wait the curtains out."},
	"Zenith Marshal": {"what": "A tall commander in star-glass plate, evolved from the Bogmarshal. It leads a squad and plants a banner that carries one Royal aspect.",
		"special": "Aspect banner: while it stands, its squad strikes with the aspect. Sun burns, Moon pulls you toward the striker, Star shocks (twice when two strike close together). It cycles Sun, Moon, Star each time it plants.",
		"tell": "It throws a banner; a pop-up names the aspect and the cloth changes colour: gold (Sun), violet (Moon), white (Star).",
		"answer": "Break the banner (a few melee hits) or drop the marshal first. Fight outside the banner's ring and its squad loses the aspect."},
	"Starmote": {"what": "A spark that hatches in packs from fallen-star husks, evolved from the Splicerling. It latches on and drains your MP.",
		"special": "Latches and drains MP. When one dies, every other Starmote within a few metres flares: a red ring, then a small blast.",
		"tell": "A coil, then a red circle where it lands. A flare shows as a red ring round each nearby mote before it goes off.",
		"answer": "Smash the husk before it hatches. Kill motes apart, or all at once, and stand outside the rings."},
	"Comet Toad": {"what": "A star-shelled toad, evolved from the Voltoad. It swipes and pulls with its tongue, and now and then leaps out of sight and drops like a comet.",
		"special": "Comet drop: a faint ring follows you, then locks and a red circle fills; it lands there for a heavy blow. The crater it leaves is a Starhook anchor for a while.",
		"tell": "A long crouch, then it vanishes. A ring trails you; when it locks it turns red.",
		"answer": "Keep moving while the ring follows, then step out the moment it locks. Hook the crater, or hit the open toad."},
	"Voidstalker": {"what": "A moon-pale stalker, evolved from the Cablestalker. It runs along seams of moonlight under the floor.",
		"special": "Snare: a red ring closes round your feet and Binds you, then the cable drags you toward the nearest edge. The drag stops well short of the edge.",
		"tell": "A pale line of light running along the floor, then a red ring round your feet.",
		"answer": "Step out of the ring. If you are caught, the drag will never take you off the isle."},
	"Prism Sentry": {"what": "A rooted lens turret, evolved from the Sentry. Its beam bounces off mirrors.",
		"special": "Beam: a sight line tracks you, locks, and a red lane fills along the whole path, bounces included. The shot follows the lane.",
		"tell": "A thin sight line, then a lane that bends at every mirror.",
		"answer": "Break the line by moving round, or stand outside the lane. Blind it with the Sunlens to fizzle the shot, or turn a mirror so the beam comes back through it."},
	"Spout Pup": {"what": "A small Leviathan that rises from an empty well and lobs brine. It never moves.",
		"special": "Blast: a red circle on you, then a second blast.",
		"tell": "The pup glows and a red circle fills.",
		"answer": "Leave the circle; kill the pup to free its well."},
	"Sluiceguard": {"what": "The Spire's mini-boss: an armoured gate-keeper that walks you down.",
		"special": "Shield Charge, Floodgate and Sluice Jets, by turns.",
		"tell": "Each move shows a red line, circle or cross before it lands. The geysers at the room's edge send their water in to you: three red rings, one after another.",
		"answer": "Parry it to open its armour, then hit it: it takes half damage while armoured. When the rings come at you, step round it and keep hitting."},
	"Thornwarden": {"what": "Blightroot Hollow's mini-boss: a hulking root-clad warden that stands rooted and turns slowly.",
		"special": "Thorn lines, a root ring and the Uproot charge, by turns.",
		"tell": "Three red lines fan toward you; a ring of red circles fills round it; a long red line before it charges.",
		"answer": "Hit it from behind, or while it is stuck in the mud after a charge: its bark takes half damage from the front."},
	"Dawn Lion": {"what": "A Royal guard of the Sun: a tawny lion ringed by a mane of gold-white light. It pounces and its glare is a weapon.",
		"special": "Pounce: it leaps onto a red circle and Burns what it lands on. Its glare heats you: 1.5 seconds in its sunlit cone and you Burn.",
		"tell": "It crouches while a red circle fills where you stand; a gold shimmer and a hum rise on you while its glare heats.",
		"answer": "Fight from its sides or back, out of the cone: that is the shade. Leave the circle, then hit it in its long recovery."},
	"Tidemoth": {"what": "A Royal guard of the Moon: a silver-violet moth that drifts above the isle and pulses gravity.",
		"special": "Gravity ring: a pull toward the centre, then a pulse that hurts the centre and a push out. Pulls and pushes stop at an isle's edge.",
		"tell": "A red ring fills under it and its wings go wide and still; a violet swirl and a hum follow.",
		"answer": "Stand at the ring's rim and walk out as it pulls, or stay clear of the red centre when it pulses. It sinks low after: strike then."},
	"Starstag": {"what": "A Royal guard of the Star: a tall blue-grey stag whose antlers end in star nodes.",
		"special": "Constellation: star nodes rise round you and lines between them go live one after another (Thunder and Shock). Jump a low line or stand clear.",
		"tell": "It lowers its antlers and the nodes rise; each line shows red 0.9 seconds before it goes live.",
		"answer": "Break a node (a blow, a shot or the Starhook) and its lines go dark. Watch the order: step out of each lane in turn."},
	"Patient Nine": {"what": "The Crucible's first mini-boss: the ninth subject, a long-limbed grafted hopper years in a tank. An experiment: Burn lasts half again as long on it.",
		"special": "The pipe run, a chain of three pounces, blasts from three tanks at once, a wide slam in the middle of the pen and, once hurt, the graft surge.",
		"tell": "A bulge and sparks run along the pipes, then a red circle at the tank it will burst from; a red line before each pounce; it gulps at a tank before it heals.",
		"answer": "Stay out of the circle: a burst that misses leaves it stuck in the tank. Smash the tanks so it has nothing to drink."},
	"Bellwether": {"what": "The Rot Shepherd, the Knellborn of the Wether Barrow: a colossal rotting ram that led its flock underground with a piece of the great sky bell yoked on its shoulders.",
		"special": "Horn hook, the Drive (three charges), poison rain, roots, the Rot Tide, the Lost Flock, and the Knell: it closes a bell of sound round itself and tolls three times.",
		"tell": "A red cone before the horns; a red lane before each charge, and a second beside it when a ghost ram runs along; red circles before the rain; half the hall goes red before the tide, then the other half. The flock's lanes are all red but one gap.",
		"answer": "Step off each lane on the side the ghost isn't. The last charge leaves its horns in the wall, a missed hook leaves them in the turf: strike then. For the tide stand near the middle line and cross once the first half has gone. For the flock walk into the gap, then on to the next. Its rain and tide poison. Don't lead it in circles: the ground sours where it has been. A patch of rot crawls after it all fight and creeps round it to you while it is stuck: walk round ahead of it."},
	"Klaxon": {"what": "The Hammer-Tail, the Knellborn of the Strike Floor: an iron scorpion the works under the Crucible built to strike bells, with a piece of the great sky bell in its back. Nobody ever told it to stop.",
		"special": "Pincer snap, Hammerfall (the tail comes down where you are, three or four times), a low turning beam, core vents, live rails, and the Knell: it closes a bell of sound round itself and tolls three times.",
		"tell": "A red cone before the pincers; a red circle where each hammer blow will land; a red line and a wedge that shows which way the beam will turn; red circles marching out from it before the vents; red lanes before the rails.",
		"answer": "Step off the hammer's mark, then jump the ring it sends out: the last blow sticks in the floor, and missed pincers jam. Strike then. Jump the beam as its arm reaches you. On the rails stand in a dark lane, then cross as the others light. The deck stays live while it is stuck: strike from a dark plate. Half the plates never light."},
	"Vesper": {"what": "The Folded Bell, the Knellborn of the Nadir: a great night bat that hung its piece of the sky bell over itself to sleep under. With its wings shut it is the bell.",
		"special": "Wing cut, Resound (four blasts where you are, then the same four again), falling stars, a gravity well, circling orbs, and the Knell: it closes a bell of sound round itself and tolls three times.",
		"tell": "A red cone before the wings, and a second just after through the same cone; a red circle for every blast. A silver ring left on the floor marks a spot that will sound again.",
		"answer": "Whatever it rings sounds again in the same place, a little wider. Keep walking on in one direction and let the first pass draw the marks behind you; don't step back onto a silver ring. When Resound is over its voice is spent: strike then, and keep walking round it, ahead of the comets. Anywhere else, jump them."},
	"Custodian": {"what": "The Crucible's second mini-boss: a security mech twice a Bulwark's size, guarding generator 3 on the Reactor's gantry. A robot: plated all round but its back.",
		"special": "Lockdown, a low sweeping beam, a stomp that marches at you, static rain once hurt, and the heat vent.",
		"tell": "A red circle fills the floor before its laser posts rise; a red circle round it before the beam turns; steam pours from its back as it vents.",
		"answer": "Break a post to step through the closing square; jump the low beam. After a Lockdown it vents for 2.5 s: hit its open back. Shock short-circuits it."},
	"Spire Leviathan": {"what": "The boss of the Drowned Spire: a storm-serpent in four wells round a pylon.",
		"special": "Breach, lunge, storm grid, rising water.",
		"tell": "Foam boils where it will breach; a red line shows every lunge.",
		"answer": "Where you stand is the answer. Hit it when it is stranded."},
	"Gloam Matriarch": {"what": "The boss of Blightroot Hollow: a colossal toad queen in a flooded arena of lily islands, a venom sac on her back.",
		"special": "Leap and belly-flop with a mudwave, tongue lash, bite, a hunt from under the mud, and slow venom shots in fans, rings, spirals and a driving rain.",
		"tell": "She croaks and swells while a red shadow fills where you stand; a red lane before her tongue; a red cone before her bite; a red circle where she will erupt; red arrows on the floor where a shot will fly.",
		"answer": "Step out of the shadow, jump the wave, then hit her while she is sunk in the mud. Shots are slower than you: walk through the gaps, jump one, or stand behind a pillar. Put a pillar in her tongue's lane: she pulls it down on herself. Light her gloom while she stands in it."},
	"Astrarch": {"what": "The Royal of the Starfall Sanctum: a stag whose body is a constellation, in a hall whose stars fight beside it.",
		"special": "Starfall (a volley of falling stars), Constellation Lines (lines between the star nodes go live in sequence), Comet Charge. The stars on the walls fire lines across the floor the whole fight.",
		"tell": "Red rings close on the floor before the stars land; the lines show red before they burn gold; a red lane before it charges.",
		"answer": "Step out of the rings, jump the low lines, step off the tall ones. A star's crater is a Starhook anchor for six seconds: pull the burning star into its crown. Hook a lit star on the wall and its line goes dark while the star falls on the Astrarch. It kneels after Starfall; a charge that misses pins its antlers in the wall. Guards drop in and red circles land where you stand, so keep moving. Hurt it too fast and it turns blue (Unbroken) until it has made its moves."},
	"Tolmarrow": {"what": "The Drowned Bell, the first of the four Knellborn: a colossal hermit crab at the bottom of the Sunken Belfry that wears a piece of the great sky bell as its shell.",
		"special": "Claw slam, Bell Roll, a blow on one of the hall's six great bells, geysers, crossing tides, a storm grid, and the Knell: it closes a bell of sound round itself and tolls three times.",
		"tell": "A red cone before the claw; a red lane before each roll, three in a row; red circles before the vents; blue tiles in the storm are safe. A bell on the wall swings, with a red circle under it, before it sends out its ring. The boss bar counts the Knell down and names the health you need.",
		"answer": "Walk out of the cone and hit the stuck claw. Step off each lane as it is drawn; the last roll leaves it on its back. The hall's bells toll by themselves: jump the red ring, or walk out of its reach. When the crab is beside a bell and STRIKE hangs under it, hit the bell: that shakes the crab and fills its break gauge. In a Knell, jump the rings and break the bell: every different status on it helps. Can't break it? Be above the health it names when the third toll comes. Its heavy blows leave a wound that hurts again after six seconds unless you heal that much first."},
	"Wickgulper": {"what": "A colossus of the endless Deep, met in one cave of every tenth depth below the Drowned Gate: a cave angler as big as a cart, nearly blind, that crawls on its fins and eats light.",
		"special": "It swallows the lights you stand in. It also lunges through you to the wall, snaps at what is close, and flings little false lamps that burst.",
		"tell": "A red lane to a light means it is going for that light, not for you: get out of it. A red lane through you is the lunge; a red cone, the snap; a red ring round each false lamp. The lamp over its mouth looks like the Glimmerwick's, but no light of its own ever holds off the Hush.",
		"answer": "Let it eat. A light sticks in its throat and leaves it choking and open, and shines through its side, so you are safe close to it. A glowseed on the floor is what it wants most, and holds it longest. A lunge that catches nobody hangs its jaws in the wall. While it is stuck the cave strikes where you stand beside it: step round it."},
	"Lode Warden": {"what": "The boss of the Drowned Gate, twelve depths down the Lantern Deep: a blind burrower as wide as a tunnel, with a crag of magnet stone on its back and the miners' five great lamps stuck in it.",
		"special": "A rush across the hall, a rake, a slam that brings the roof down, a Pull that drags you and the walls' iron to it, and at the end it drinks every light and hunts from under the floor.",
		"tell": "It puts its nose down and a red lane runs through you; a red cone before the rake; a red ring where its hands or the roof will land. In the Pull a red ring round it fills until its hands meet. Under the floor its glow shows where it is.",
		"answer": "Stand so an iron lamp-post is in its lane: the magnet slams onto it and it hangs there, open. That post's lamp goes out, so choose which. Strike the lamps on its back while it is open: each one that breaks rolls free and burns as a small safe circle."},
	"Zenith Sovereign": {"what": "The master of the Orrery Citadel: a robed celestial at the heart of a great orrery of three turning rings, gold Sun, silver Moon, white Star.",
		"special": "Zenith Lance, Orbit and Crown Pull of its own, and a signature move borrowed from the Solarch, Lunarch or Astrarch each cycle. Early on it calls two elite guards and a Zenith Marshal.",
		"tell": "A pillar warning on you, then two where you will run; spheres hang dim before they sweep out; the floor ring shows before it turns. The ring that will lend its move glows softly, then eases onto the north line with a long light and its own chime.",
		"answer": "Read the rings: the glowing ring's emblem (a diamond, a hoop, a spike) tells which Royal's move comes. Survive it, then use the three-second lock: the core takes more damage, and only that ring's gem can be broken. Breaking a gem silences that Royal's moves for good. Hurt it too fast and it turns blue (Unbroken) until it has been through two rings; its open gem can still be broken then. Its guards come once: kill the Marshal first and the squad breaks. Her rings also sweep a low red beam round her, even while she is locked: jump it, or keep walking ahead of it."},
	"Specimen Zero": {"what": "The boss of the Crucible: the lab's first success, a huge grafted creature locked in a containment harness mech.",
		"special": "A sweeping beam from its shoulders (low, then tall), lunges in a row, each slam spitting sparks and leaving shock puddles. The hall's own containment line swings over it all fight; in the Breach, coolant channels and more prisms.",
		"tell": "Its core flares and the beam's start lies red on the floor, with a blue ring where the tall beam has its gap; a red lane before each lunge, red circles for the sparks.",
		"answer": "Jump the low beam, stand in the blue ring for the tall one, then hit its bare core while it vents, hopping the containment line as it comes through. Step out of the last lane and it pins its own arm."},
	"Solarch": {"what": "The Sun Royal and the boss of the Dawn Sanctum: a great winged lion with a corona mane, in a round sun-court of four shade pillars and four turnable mirrors.",
		"special": "Corona Beam (a beam that sweeps and bounces off the mirrors), Sunfall Pounce (a leap that leaves a molten ring), Glare (the whole court burns). Fire blows hurt more without Fire resistance.",
		"tell": "Its mane flares and the beam's first and last lines lie red on the floor, bounces included; a red circle where you stand before the pounce; the court glows red for 2.5 s before Glare, with the pillars' shade in blue.",
		"answer": "Keep out of the swept lines or put a pillar between you and the beam, jump clear of the red circle, and stand in a pillar's shade for the Glare. When the mane dims it pants: hit it then, or from behind, to break the corona. Guards drop in and red circles land where you stand, so keep moving. Hurt it too fast and it turns blue (Unbroken) until it has made its moves."},
	"Lunarch": {"what": "The Moon Royal of the Moonwell Sanctum: a vast moon moth with crescent wings and a glowing moon-disk on its back, over five isles in the cloud sea.",
		"special": "Gravity Well (a pull you can out-walk, then a push), Tide Ring (a low wave you jump; two at once late), and Mirror Phase: two moon copies that hit but take no damage.",
		"tell": "A violet ring with a red core under you; a ring filling out across the floor from the moth; a red lane from each copy. The real moth casts a shadow on the ground; the copies have none.",
		"answer": "Jump the tide ring, walk out of the well, and watch the shadow in Mirror Phase. After a tide ring it folds its wings and sinks: hit it hard, and hook the star anchor over its back to break the moon-disk. The sea also washes over the isle by itself, even while the wings are folded: jump the wave. Guards drop in and red circles land where you stand, so keep moving. Hurt it too fast and it turns blue (Unbroken) until it has made its moves."},
}

## Boss entries in tiers: what you read before and after beating them. `spoiler` is the notice
## shown until it falls; `phases` is the detail shown after.
const BOSS_TEXT := {
	"Sluiceguard": {"phases": "It rotates three telegraphed specials: Shield Charge (a long line, then it barrels down it), Floodgate (a wide circle round itself) and Sluice Jets (four jets in a cross or an X). Its armour takes half damage unless you parried it in the last few seconds, and it drops the Spire Key."},
	"Thornwarden": {"phases": "It rotates three telegraphed specials: a root ring (red circles round it; the roots bind), thorn lines (three red lines fanning toward you) and Uproot (a long red line, then it charges down it and sticks in the mud for 2.5 s: its bark is open and it takes half again as much). Its bark takes half damage from the front; its back is open. Its room fights too: a red strip lights from wall to wall where you stand and thorns race down it, and one comes through it whenever it is open: hit, step, hit. Below half health those briars leave a hedge of roots behind for a few seconds; stand behind it and a charge tangles in it for longer. Burst a rot bulb beside it, or lure its charge over one: its bark rots and it kneels for five seconds, open from every side. Clearing its room drops the Rot Key."},
	"Patient Nine": {"phases": "It dives into a tank and runs through the overhead pipes (a bulge and sparks show where) to the tank nearest you; a red circle shows there for 0.8 s before it bursts out. If the burst catches nobody it is stuck half out of the tank for 2.5 s: it takes half again as much and its break gauge fills twice as fast. Three pounces (short, short, long) leave Shock puddles. The pipes also overload: red circles at the three tanks nearest you, then they blast. And it hops to the middle for a wide slam that sends puddles out along three spokes: run to the rim. Lasers in the pen's walls line up with you and fire, more of them as the fight goes on, and one crosses it whenever it is stuck or toppled: hit, step, hit. Below half health the pen's coolant vents wake and it drinks from an unbroken tank to heal a tenth of its health: smash the tank first, or stand in line with it and let the laser do it. At three quarters of its health it calls Elites, at a quarter a Super Elite, and nothing hurts it until they fall. Clearing its pen drops the Override Key."},
	"Custodian": {"phases": "It rotates a Lockdown (a red circle, then four laser posts rise on a square round the gantry and close in for nine seconds; each post breaks in two blows, and breaking one darkens its two beams) and a low sweep (a red circle round it, then a beam from its chest turns once: jump it). Between them it stomps: three red circles march toward you, so walk sideways. Below half health static rains on five red circles at once, one of them on you. When a Lockdown ends, however it ends, it vents heat for 2.5 s: the plates and shield are down, it takes half again as much damage and its break gauge fills twice as fast. Below half health the square closes tighter and the beam turns faster. A Shock at full stacks short-circuits it into the break gauge. The gantry cleans itself: a curtain of coolant crosses it from end to end, with one dry gap whose lane is blue, and it comes to the Custodian whenever it vents or topples: hit, step into the gap, hit. Shock plates go live by turns, two at first and four from half health. The curtain soaks it: lure it onto a live plate while it is wet and it short-circuits. Clearing the gantry frees generator 3."},
	"Gloam Matriarch": {"phases": "A loop, not a timer: she croaks and swells (a red shadow fills where you stand), leaps, belly-flops (a pool of gloom is left) and sinks to the hips in the mud: that is your opening (more damage, the break gauge fills twice as fast, the venom sac can be hit from any side; from behind it can be hit at any time). Her tongue lashes down a red lane and drags you in; a miss lodges it for a short opening, and if it meets a root pillar she hauls the pillar down on herself: your longest opening, at double damage, once per pillar. Stay in front of her and she bites: a miss sticks her fangs. Each flop sends a low mudwave out: jump it. All the while she spits slow venom: each shot swells first, red arrows on the floor showing its way, then flies slower than you run. Fans come at you (step aside), rings have three gaps (walk to one), a spiral turns (walk round with it). A jump clears a shot, a guard stops it, pillars and walls eat it. After a long pattern she is winded: strike. Her gloom creeps, and pools that meet join up. Fire burns away everything that is joined: a fire spell, a fire weapon, or a coal from one of the two ember blooms (blue rings), which any blow knocks loose. If she is in the blaze she takes a heavy hit, more for a bigger web; the red circles show where not to stand. Left alone it dries up. Frogs left alive are eaten, and each one heals her. A full break gauge topples her. Lily (100–65% HP); Bloom (below 65%: the mere rises along the walls, spore blooms open on the islands in waves, the sac drives venom in from the far wall, row after row with open lanes, her pools spit at you, spores and her wake spread the gloom until she floods the floor and drowns it, she leaps twice in a row, and she dives to hunt you from under the mud: run from the wake, leave the red circle, strike as she sinks); Rot Tide (below 30%: a toxic tide rises on every side up to the outer islands; a valve on each side's dry edge drains it back to mud; gloom the tide feeds never dries, but fire runs along it and burns that side of the tide off for a while; she slams root lines toward you, erupts twice in a row and leaps three times, sinking only after the last). While the sac is whole, an egg clutch drops behind her at every 20% of her health as she heaves up: smash it before it hatches. Bursting the sac thins the rain, stops the brood, shrinks her pools, and pays a second Gloam Core."},
	"Bellwether": {"phases": "The Tolling (100-65% HP): horn hook, poison rain, the Drive and the roots, then a Knell. The Rot (below 65%, opened by a Knell): the ground sours behind it as it walks and charges, a ghost ram runs beside each charge, the Rot Tide takes one half of the hall and then the other, and rings come in pairs. The Lost Flock (below 30%, opened by a Knell): its dead cross the hall from wall to wall with one gap, twice in a row, and once more while it tolls. The Knell works as every Knellborn's does: every different status on its shell helps, and unbroken it takes 35, 45 or 55% of your health by phase. The bell on its shoulders can be broken while it is open: the Knell is thinner from then on and the kill pays one more roll. The other Knellborn you have beaten ring back from the second phase on."},
	"Klaxon": {"phases": "The Tolling (100-65% HP): pincer snap, the rails, Hammerfall and the low sweep, then a Knell; six plates of the deck go live together, again and again. Live Floor (below 65%, opened by a Knell): six more plates take turns with them, and the rest never go live; its core vents in marching spokes, and rings of a Knell come in pairs. The current keeps running while it is stuck, and at half pace while it is toppled: hit it from a dark plate. The Hammer Never Stops (below 30%, opened by a Knell): its bell beats time every two and a half seconds under everything else, and on each beat the deck arcs where you stand; Hammerfall is four blows, and the rails light while it tolls. The Knell works as every Knellborn's does: every different status on its shell helps, and unbroken it takes 35, 45 or 55% of your health by phase. The bell in its back can be broken while it is open: the Knell is thinner from then on and the kill pays one more roll. The other Knellborn you have beaten ring back from the second phase on."},
	"Vesper": {"phases": "The Tolling (100-65% HP): wing cut, starfall, Resound and orbs, each ringing twice, then a Knell; a low comet runs the chart's silver circle. Lights Out (below 65%, opened by a Knell): the hall goes dark, your lantern lights, and a second comet joins it; rings of a Knell come in pairs. The Third Echo (below 30%, opened by a Knell): everything it rings sounds three times, wider each time, the outer circle has its comets too, and between two tolls a mark falls where you stand and sounds again. In a long opening the silver circle's comets run round Vesper instead, at half pace while it is toppled: walk on ahead of them or jump. The Knell works as every Knellborn's does: every different status on its shell helps, and unbroken it takes 35, 45 or 55% of your health by phase. The bell on its shoulders can be broken while it is open: the Knell is thinner from then on and the kill pays one more roll. The other Knellborn you have beaten ring back from the second phase on. Beat all four and The Whole Bell is yours."},
	"Tolmarrow": {"phases": "The Tolling (100-65% HP): claw slam, geysers, Bell Roll, a blow on a bell and the crossing tides, then a Knell. One of the hall's bells tolls every six seconds, and the nearest one as it falls; a roll that ends at a bell rings it. After it strikes a bell its claw is numb and it is open. High Water (below 65%, opened by a Knell): the hall floods along its walls, rings come in pairs, the bell across the hall answers each one, and a roll that hits a wall rings off it. The Drowned Peal (below 30%, opened by a Knell): rolls leave deep water behind, and the storm grid falls while it tolls. The Knell's bell breaks 12% faster for every different status on it, up to four; broken in time, it topples. Not broken, the third toll takes 35, 45 or 55% of your health by phase and no guard stops it. The piece of the bell on its back can be broken while it is open: the Knell is thinner from then on and the kill pays one more roll. A bell you strike beside it fills 22% of its break gauge, then needs twelve seconds before it can again. Every other Knellborn you have beaten rings back from the second phase on: it borrows their signature move, and pays more for it."},
	"Wickgulper": {"phases": "Hungry (100-50% HP): Gulp, Snap, false lamps and Lunge among four glowcaps, which grow back a while after it eats them; it never takes the last. While it chokes it takes half again as much damage and its break gauge fills twice as fast, and its lure can be broken: after that it flings one false lamp instead of several, and pays an extra drop. Dark Water (below 50%): it drinks the Glimmerwick's lamp, all four of the cave's hazards are awake along the walls (two are from the start), and it lunges twice. A full break gauge topples it for five seconds, and it coughs the lamp up again. On Nightmare it drops a Fault Key as strong as its depth."},
	"Lode Warden": {"phases": "Lamplight (100-65% HP): Rush, Rake and Slam under four lit posts. A post in the Rush's lane catches it for four seconds: your main opening (half again as much damage, the break gauge fills twice as fast, its lamps can be broken). A caught post goes dark; caught again, it comes down. All through the fight ore carts run the rails across the hall and loose iron is dragged through where you stand, also while it is open. A cart that runs into it while it is open hurts it, fills its gauge and cracks a lamp: get it caught across a rail. The Pull (below 65%): it hums, the iron on the walls flies to it down red lanes and you are dragged with it; walk away from it and be out of the ring when its hands meet. It wears the iron and takes about half damage until it throws it off, then lies open for three seconds. Every lamp you have broken weakens the Pull. It also goes for the posts that still burn and eats their light. When a post dies, creatures crawl in with lamps on their backs: kill one and its light burns where it fell for a while, holds off the Hush, and draws the next Rush. Lights Out (below 30%): it drinks the posts and the Glimmerwick's lamp. Only the lamps you freed and those the creatures drop hold off the Hush, and more creatures come whenever no light is left. The roof starts to fall. It dives and follows you: step out of the red ring, and if the last leap misses it is stuck half out of the ground. A full break gauge topples it."},
	"Zenith Sovereign": {"phases": "A loop: one of its own moves, then the ring nearest the north line glows, eases onto it with a chime, and the Sovereign borrows that Royal's signature move; afterwards the ring locks to it for three seconds and the core is open (more damage, the break gauge fills twice as fast). Its crown has three gems, one per Royal: each can be struck only in its own ring's lock, and a broken gem takes that Royal's moves out of the rotation and darkens its ring. A full break gauge topples it. Alignment (100–65% HP): one ring at a time. When a gem breaks the other two seal until the next phase, so each phase can silence one Royal. Conjunction (below 65%): the two rings nearest north line up together and their moves come as a pair: a pull, then the sweeping beam; falling stars over a low wave; or star lines, then a charge through them. Each blow of a pair is weaker, and the ring that came first stays locked for longer. At half health and again near a fifth, a pale echo of a Royal stands on a ring and winds up that Royal's move: kill it first and the move never comes. The Orrery Breaks (below 30%): the floor cracks red for three seconds, then all but the isles falls. A fall costs some health and puts you back on the last isle. It is shielded then, and your blows only spark: turn the Sunlens on the marked Sun isle's mirror, so the light bounces onto its crown. Straight light does nothing. The longer this phase lasts the faster the rings turn, but no warning gets shorter."},
	"Astrarch": {"phases": "A loop, not a timer: Starfall (red rings, then craters), Constellation Lines (low, then tall, three at a time), Comet Charge (a red lane, then it runs on to the wall). After Starfall it kneels; a miss at the wall pins its antlers: both are your openings (more damage, the break gauge fills faster). Hook-pull a burning star into the antler crown, or strike the crown while it is pinned: broken, the lines go live two at a time. The stars on the walls fire a line at a time from the start, through its openings too (slower while it is toppled). Second phase: the stars circle the hall and fire two lines out of one star, some of them tall. Third: the lines cross where you stand, and stars keep falling, even while it kneels."},
	"Specimen Zero": {"phases": "A loop, not a timer: its core flares (the beam's start lies red on the floor, a blue ring marks the gap), then the beam sweeps a full turn low (jump it) and a full turn tall with a gap (stand in the blue ring); then the harness overheats and vents: that is your opening (more damage, the break gauge fills twice as fast, the emitter array can be hit from any side; from behind it can be hit at any time). It lunges twice in a row (three times in Meltdown), each down a red lane into a slam that leaves a shock puddle and spits sparks, one where you stand; if the last lunge hit nothing its arm is pinned in the floor for a short opening. The containment line, a low beam from wall to wall, swings to and fro over it from the start, also while it is open: hit from one side, hop the line, hit from the other (it runs at half pace while it is toppled). A prism and the coolant receiver stand from the start: a blow turns the prism, a blue line on the floor shows where it would send a beam, and when that line reaches the receiver its next sweep over the prism floods the harness for a long vent. A full break gauge topples it. Containment (100–65% HP); Breach (below 65%: coolant channels split the floor into four platforms with rails across them, and three more prisms rise). Meltdown (below 30%): it tears free, faster and feral, and every blow sets you burning; reactor lasers cross the floor between its moves and belts drag you toward the coolant. While the array is whole, repair drones fly in as it weakens and tether to the harness: break them before the red line has held 5 s or the break gauge drains by half. Breaking the emitter array ends the full sweeps (only a short arc remains), sends the drones off, and the south wall's emitter fires through the prisms instead."},
	"Lunarch": {"phases": "A loop, not a timer: wells and tide rings; after a tide ring it folds its wings and sinks to the isle: that is your opening (more damage, the break gauge fills twice as fast, and a star anchor appears over its back: hook up and strike the moon-disk). A full break gauge topples it. Waxing (100–65% HP); Gibbous (below 65%: the bridges fade sooner, it flies between the isles, and Mirror Phase splits it into two copies that hit but take no damage: the real one casts a shadow, and the Sunlens shows the copies at once); Full Moon (below 30%: low gravity over every isle, jumps float, and two tide rings come one after the other). Breaking the moon-disk ends Mirror Phase and pays one more roll. No move pushes you off an isle."},
	"Spire Leviathan": {"phases": "A loop, not a timer: it dives, breaches at a well (red circle), rises, throws a string of moves, lunges, and is then stranded: that is your opening (more damage, the break gauge fills faster). A full break gauge topples it. No phase ends before it has lunged. Tide (100–65% HP: the crown is dark and can't be hurt), Storm (65–30%: the crown lights and can be broken in an opening, chain lightning, the storm grid every 18 s, find the safe tiles), Drowning (below 30%: water rises along the walls, shorter dives, a double lunge). A Spout Pup rises at every 20% of its health. Breaking the crown pays a second Prime Heart."},
	"Solarch": {"phases": "A loop: its mane flares, a beam sweeps across the court and bounces off every mirror it meets (where the mirrors point decides where it is safe, and a pillar stops it), then the mane dims and it pants for 2.5 s: that is your opening (more damage, the break gauge fills twice as fast, the mane can be hit from any side; from behind it can be hit at any time). Sunfall Pounce leaps onto a red circle and leaves a molten ring for 4 s; Glare heats the whole court and only a pillar's shade is safe. A full break gauge topples it. The court itself fights too: flares burst from the floor after a closing red ring, and sun-eyes on the rim fire beams off the mirrors after a dashed red line; all of it rests while it roars or lies toppled, and no flare reaches a pillar's shade. Dawn (100–65% HP: two flares); Zenith (below 65%: the mirrors begin to turn on their own, a notch at a time, four flares and one sun-eye); Noon (below 30%: the pillars crack and fall one by one, each after a red circle, so the shade shrinks, with six flares and both sun-eyes; the last pillar never falls). Breaking the corona ends the beam's bounces, halves Glare's burn, and pays one more roll. It drops the Sunlens and the Sun seal."}
}

# --- Hazards -------------------------------------------------------------------------------------

const HAZARD_TEXT := {
	FloorHazard.Kind.SHOCK: {"title": "Shock grating", "element": "Thunder",
		"warn": "The panel lights red for a moment before it is live; live panels crackle with arcs. Neighbouring panels are out of step, so a charge rolls down a corridor.",
		"does": "Zaps anything standing on it every half second while live. Cut by Thunder resistance."},
	FloorHazard.Kind.GEYSER: {"title": "Geyser vent", "element": "Water",
		"warn": "A red circle fills over the vent before it erupts.",
		"does": "Damages and throws you clear of the vent. Step aside, or wait it out. Cut by Water resistance."},
	FloorHazard.Kind.MIRE: {"title": "Mire", "element": "none",
		"warn": "Sludge on the floor is always safe to look at: it never changes.",
		"does": "Harmless, but you wade at about half speed. It matters most when an ambush drops in while you stand in it."},
	FloorHazard.Kind.POISON: {"title": "Spore trap", "element": "Dark",
		"warn": "A mound of puffballs. Step on it and it hisses, with a red ring at the cloud's reach, before it bursts.",
		"does": "The cloud poisons everyone in it, and Poison keeps ticking after you leave. Then it re-arms. Cut by Dark resistance."},
	FloorHazard.Kind.TOXIC: {"title": "Toxic pool", "element": "Dark",
		"warn": "Green-violet sludge that always bubbles. Wade in and it froths up with a thin red outline before the poison starts.",
		"does": "Slows you to half speed and keeps a weaker Poison refreshed while you stand in it; the poison keeps ticking after you leave. Cut by Dark resistance."},
	FloorHazard.Kind.ROOTS: {"title": "Grasping roots", "element": "Ground",
		"warn": "A tangle of roots on a low mound. Step on it and they rustle, with a red ring closing in for under a second.",
		"does": "Snap shut and Bind you for 1.5 seconds: you cannot move, though you can still swing and cast. Then they re-arm. Cut by Ground resistance."},
	FloorHazard.Kind.COOLANT: {"title": "Coolant vent", "element": "Water",
		"warn": "A frosted vent with a red circle that fills over a second before it bursts.",
		"does": "Damages, shoves you back a little and Chills you: Chill shortens your jump, so watch the gap you are about to cross. Cut by Water resistance."},
	FloorHazard.Kind.SAND: {"title": "Quicksand", "element": "none",
		"warn": "Pale sand pours into a hidden room. A sand cuff climbs your legs as the meter fills, and a muffled heartbeat starts. Later the sand swirls toward the plinth, with a red ring at its lip.",
		"does": "Slows you a little and sinks you while you stand or crawl; keep moving, jump or stand on a stone slab and it drains. A full meter drags you under and spits you out at the entrance Sand-choked (-10% attack speed until you leave the dungeon). Cracked slabs shake, then drop."},
	FloorHazard.Kind.CONVEYOR: {"title": "Conveyor lane", "element": "none",
		"warn": "A dark belt with chevrons that slide the way it carries. It never hurts.",
		"does": "Carries you, and enemies, along the lane at a walking pace. Fight with it or against it; some switches turn it round."},
}
## Region 3's lasers, one codex entry (met once you walk near any beam).
const LASER_TEXT := {"title": "Security lasers", "element": "Fire",
	"warn": "Beams ride on lit rails and posts. Each live beam is one bright line: knee high, jump it; a full curtain, walk round it. Small floor arrows show where a moving beam is heading, a dashed line that fills in shows where a still one will fire, and it hums. A thin amber line is a tripwire: it hurts nobody but raises the alarm.",
	"does": "A beam costs a share of max HP and Burns you, once per pass; Fire resistance cuts it. Tall beams are walked round; low beams (knee height) are jumped with a held jump. You are skipped while jolted or Bound, since you could not jump.",
	"run": "A laser run is a corridor to a relay: step on its start plate and the shutter slams, the run's beams wake and a purge wall of red bars advances behind you, a barred floor band pulsing ahead of it and a hum climbing as it nears. Reach the kill switch at the end to power every beam down. If the wall catches you it burns once and throws you ahead of it; it never kills and never throws you into a beam. It waits while you are jolted or Bound. Your time earns Bronze, Silver or Gold."}

# --- Disks ---------------------------------------------------------------------------------------

const DISK_TEXT := {
	&"hp_disk_a": "Restores HP at once. The quick way back to health, bought at the Disk Shop.",
	&"mp_disk_a": "Restores MP at once for spells.",
	&"purge_disk_a": "Takes one stack off each debuff, the one closest to running out. Buffs stay.",
	&"cure_disk": "Removes every debuff at once. Buffs stay.",
	&"glowseed": "Lights your way in the Lantern Deep: throw one ahead and walk to it. Its circle draws in over its last seconds. Bought from Marrow with deepglass.",
	&"blast_cap": "Breaks a cracked seam in the Lantern Deep at once and hurts every enemy near it. It never hurts you. Bought from Marrow with deepglass.",
	&"gate_disk": "Opens a way back to camp (not while sealed in an ambush). Used up.",
}

# --- The camp, the world and the rest ----------------------------------------------------------------------------

## "More" topics: id -> {title, icon}. The body is built by Compendium.more_body(id).
## Pages with a body in CompendiumPages.more_body; the sections place them.
const MORE_IDS := ["camp", "world", "field", "dungeon", "ledger", "guard", "packs", "forge", "shardkeeper", "levels", "siege", "tools", "kit", "coats", "challenge", "saving", "controls"]
const MORE_TITLES := {
	"camp": ["The Frontier Camp", "map"], "world": ["Regions and dungeons", "map"], "field": ["What a field holds", "map"], "dungeon": ["What a dungeon holds", "map"], "ledger": ["The Ledger of goals", "new"],
	"guard": ["Guard and parry", "core"], "packs": ["Packs, commanders and plays", "enemy"],
	"forge": ["Forge: Prime upgrades", "upgrade"],
	"shardkeeper": ["Shards and the Shardkeeper", "shard"], "levels": ["Levels and experience", "stats"],
	"siege": ["The gate siege", "mode"], "saving": ["Saving and knock-outs", "save"],
	"controls": ["Controls", "controls"], "tools": ["Tools: Starhook and Sunlens", "quick"], "kit": ["Loadouts, locks and loot", "bag"],
	"coats": ["Coats and trophies", "evolve"], "challenge": ["Challenge Runs", "clock"],
}

const ELITE_TRAIT_TEXT := {
	EliteTraits.Trait.SHIELDED: "A shield that halves damage while it holds.",
	EliteTraits.Trait.VOLATILE: "Bursts shortly after it dies, with a warning ring first.",
	EliteTraits.Trait.HASTED: "Moves faster and winds up its blows faster.",
	EliteTraits.Trait.VAMPIRIC: "Heals itself by a share of the damage it deals.",
	EliteTraits.Trait.FRENZIED: "Late in its life it hits harder and moves faster.",
	EliteTraits.Trait.WARDED: "Resists every element strongly: elements barely help against it.",
}

# --- Fields and dungeons: what can turn up (step 713) ----------------------------------------------------------
## Every kind a trip or a run can roll has a row: [what to do, what it pays]. Names come from the kits' own TITLES;
## tests/unit/test_compendium_lists.gd holds each table to its kit, so a kind added there fails until it has a row here.

## FieldEventKit.TITLES.
const FIELD_EVENT_TEXT := {
	&"meteor": ["Stay off the red circles while the stars fall, then break the crust in the crater.", "a piece of gear, Rare or better, and a rich aether bloom"],
	&"traveler": ["Drive off the enemies round the traveller, then choose their thanks.", "a piece of gear, Rare or better, or disks, or a while of taking less damage"],
	&"elite": ["Break the war banner first: while it stands the pack is tougher and faster.", "a piece of gear, Rare or better, Epic one time in three, and shards"],
	&"rockslide": ["Two waves drop in while rocks fall on red circles. Then break the crystal seam.", "a piece of gear, Rare or better, and shards"],
	&"burrow": ["Move off the red circle as the first digger comes up, then beat them all.", "a piece of gear, Rare or better, shards and gold"],
	&"colour": ["A pack of one affinity feeds a crystal as it falls. Use the element it is weak to.", "a piece of gear, Rare or better, shards and gold"],
	&"surge": ["Stand in the ring until it is full. Smash the root pods on its rim: each one left adds an enemy to the next wave.", "a piece of gear, Rare or better, Epic one time in three, and a very rich bloom"],
	&"scout": ["Beat the guards, then hit the cage until it breaks.", "disks, and the scout shows you to a piece of gear, Rare or better"],
	&"cairns": ["Light all three cairns before the time runs out.", "a piece of gear, Rare or better, Epic one time in three"],
	&"trader": ["Look over three things at half price. You may take one.", "a bargain"],
	&"satchel": ["Something drags a chest about under the ground. Hit it each time it surfaces; only the true mound sheds gold.", "a piece of gear, Rare or better, Epic one time in three, shards and gold"],
	&"well": ["Drink for one of three boons, or pay for a wish.", "a boon for a few minutes; a wish may bring a chest or an Elite that holds one"],
	&"wisp": ["Touch it, then run through its rings of light. Each ring buys a little time.", "shards, and for all of them a piece of gear, Rare or better, Epic one time in three"],
	&"hunt": ["A named Rare roams the field. Follow its orange tracks on the map.", "a piece of gear, Rare or better, Epic one time in three, double rewards and a rich bloom"],
	&"supply": ["Clear the robots round the drop pod.", "a piece of gear, Rare or better"],
	&"specimen": ["Beat the Elite experiment that got loose.", "a piece of gear, Rare or better, Epic one time in three, and a researcher's note that studies a kind"],
	&"malfunction": ["A Bulwark is stuck against a wall. Hit it while it can't fight back.", "a piece of gear, Rare or better, shards and gold"],
	&"cache": ["Turn the prism until its beam reaches the receiver and the laser fence goes off.", "an armor schematic, and a piece of gear, Rare or better"],
}

## DungeonEventKit.TITLES, CrucibleEvents.TITLES and WanderEvents.TITLES.
const DUNGEON_EVENT_TEXT := {
	&"runaway": ["Hit the chest each time it surfaces, three times in all.", "shards, gold and the chest"],
	&"motes": ["Stand in the blue rings to catch the lights, and keep off the red ones.", "shards, and a chest if you catch enough"],
	&"wager": ["Beat a wave, then take the pot or feed the flame for a harder one. The third brings an Elite.", "the pot, and a good chest after all three"],
	&"altar": ["Give one thing: part of your health, a limp until you leave, or gold.", "a chest, a better chest, or shards"],
	&"jaws": ["Stand in the skull's mouth to pull a jewel. Get out when the ring turns red.", "shards a jewel, then a chest"],
	&"bound": ["An Elite in three chains. Every chain you break pays, and wakes it stronger.", "shards a chain, and a chest"],
	&"clutch": ["Smash the egg clusters before they hatch.", "shards, and a chest if none hatched"],
	&"bloom": ["Hold the blue ring until it is full, and step off the red circles.", "a piece of gear, Rare or better, and shards"],
	&"cocoon": ["Clear the pack, then cut the delver free.", "a piece of gear, Rare or better, Cure Disks and gold"],
	&"tide": ["The floor turns red, then hurts. Climb onto the crates and fight from there.", "a chest on the top crate"],
	&"stumps": ["Watch which stump hides the gold as they trade places, then pick.", "the cache, or a Hollowstump"],
	&"hermit": ["Trade with him.", "Cure Disks and chips at half price"],
	&"breach": ["Smash the cracked tanks before the brood inside hatches.", "shards, and a chest if none hatched"],
	&"surge": ["The floor goes live after a red warning. Fight from the crates.", "shards and a chest on the crates"],
	&"researcher": ["Clear the robots, then free the person under the rack.", "a piece of gear, Rare or better, disks, gold and a lab log"],
	&"racks": ["One Bulwark in the row is awake: its eye glows faintly. Leave the others asleep, or wake them for more of a fight.", "the rack's cache"],
	&"drone": ["Trade with it. Its blue light means it is friendly.", "Cure Disks and chips at half price"],
	&"overclock": ["Use the cover against an Elite Sentry and its squad.", "an extra drop when it falls"],
}

## DungeonEventKit.SEALED_KINDS: [name, what to do].
const SEALED_TEXT := {
	&"vault": ["Cave-in vault", "Opening the first chest starts the collapse. Take what you can, keep off the red circles and be out before the way in is blocked: caught inside, you limp until you leave the dungeon."],
	&"hoard": ["Mimic hoard", "Some chests are mimics. Look for a lid that breathes, drool at the seam or a lock without a glint, and hit those before you open them."],
	&"sands": ["Quicksand", "You sink while you stand still. Keep moving, jump, and rest on the stone slabs."],
	&"den": ["Beast's den", "One named Elite in a room that fights beside it. Breaking a part of it weakens it."],
	&"rift": ["Rift", "A short jump course that crumbles behind you. Reach the far end before the rift closes."],
}

## Wayside.KINDS: [name, what to do].
const WAYSIDE_TEXT := {
	&"launch": ["Launch pads", "Stay on a pad and it throws you onto the next, through a trail of shards."],
	&"gust": ["Gust lane", "Run with the wind along the line of lights: it carries you much faster."],
	&"hops": ["Hop trail", "Pads rise one after another up to a ledge with a small chest. Don't stop on them: they sink."],
	&"herd": ["Stampede", "Harmless critters bolt when you come near. Touch the golden one before they dive into their burrows; it stumbles now and then."],
	&"ruin": ["Leaning ruin", "Climb the broken steps to the crystal on top. Each step cracks as you land. Some towers are taller: the tallest has a ledge halfway that catches you and a chest on its crown."],
}


## "shard meteor" -> "Shard meteor".
static func cap(s: String) -> String:
	return s.left(1).to_upper() + s.substr(1)


## A key the menus fix for themselves (it can't be rebound), by the device last used.
static func menu_key(key_name: String, pad_token: String) -> String:
	return "[b]%s[/b]" % PlayerInput.prompt_text(key_name, pad_token)
