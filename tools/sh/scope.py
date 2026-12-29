#!/usr/bin/env python3
"""Which bot run a change needs, from the files it touches (skill test-scope).

Usage: python3 tools/sh/scope.py [file ...]   (no files: what this branch changed against origin/main,
plus uncommitted and untracked files). Prints the run(s) to use before merging, one per line, then why.

Runs, narrowest first:
  unit                  docs, text, skills, tools, unit tests (no bot)
  --smoke               camp, menus, HUD, field, shops, loot, items, the player (+ title bot)
  --spire               the Spire alone: its rooms, waves, bosses, the dungeon framework
  --late                the phases after the Spire: forge, evolution, save, Hard, floor hazards,
                        elite traits, statuses, the Leviathan's lightning tiles
  --split               --smoke, --spire and --late side by side (~5 min): when a change needs two of them
  --full                region 1 in one playthrough (~14 min): only for FULL_ONLY_CHECKS in the bot
                        (all kinds met, first-clear Prime, Hard unlocked by it, fresh field); never asked for here
  --region <key>        a later region's own route (gloamfen, aetherworks, skyreach); never covered by --split/--full
  --region <key> --at <siege|dungeon>   only that part of the region (files only it plays)
The hook (.claude/hooks/guard_bash.py) uses needed_runs() to question a run wider or narrower than this.
Rules are first match per file; edit RULES when a new area or file family appears.
"""
import re
import subprocess
import sys

CHEAP = ("docs/", "tests/unit/", "tools/", ".claude/", ".agents/", "README", "CLAUDE.md", "AGENTS.md",
         "CONTRIBUTING", ".gitignore", "patch-notes")
# Cheap-looking paths that are themselves part of a bot run: changing them may need one.
INFRA = ("tests/smoke_", "tests/run_tests", "tests/test_case", "tests/fixtures/", "tools/balance_",
         "tools/sh/check.sh", "tools/hits_table", "tools/boss_hits", "tools/simulate")
GAME = ("scripts/", "scenes/", "assets/", "project.godot")

# (pattern on the path, runs it needs, why). First match wins; anything else under GAME is --smoke.
# A region's part of the route ("region <key> at <start>", the --at start points of smoke_arena.gd)
# comes before the whole region: a file only one part plays starts the bot there.
RULES = [
    (r"scripts/enemies/lode_|scripts/deep/lode_",
     ["smoke"], "the Lode Warden: no bot plays the Deep, so also run tools/deep_check.gd -- gate"),
    (r"scripts/(challenge|ui)/challenge_",
     ["smoke"], "Challenge Runs: the title bot opens the pages; also run tools/challenge_check.gd (a run in the real scene)"),
    (r"scripts/deep/",
     ["smoke"], "the Lantern Deep: no bot plays it, so also run the tools/deep_check.gd parts it touches"),
    (r"wether_barrow|barrow_|bellwether|lost_flock|grave_lantern|rootways|root_stump|sap_tap",
     ["region gloamfen at below"], "the Wether Barrow under Blightroot Hollow and Bellwether (starts at the stair)"),
    (r"nadir|echo_bell|unseen_bridge|three_rings|ring_lever|eclipse|vesper",
     ["region skyreach at below"], "the Nadir under the Orrery Citadel and Vesper (starts at the stair)"),
    (r"strike_(?!prop)|circuit_plate|belt_prism|belt_brake|proving_belts|hammer_line|klaxon|hammerfall",
     ["region aetherworks at below"], "the Strike Floor under the Crucible and Klaxon (starts at the stair)"),
    (r"sunken_belfry|belfry|tolmarrow|tide_lock|peal_",
     ["region saltmere at below"], "the Sunken Belfry under the Spire and Tolmarrow (starts at the stair)"),
    (r"world/under/|knellborn|tolmarrow|scripts/enemies/knell|bell_wound|ring_volley|lane_rush|pattern_move|belfry|verdigris|smoke_under",
     ["region saltmere at below", "region gloamfen at below", "region aetherworks at below", "region skyreach at below"], "the second floors under the dungeons and their bosses (starts at the stair)"),
    (r"lockdown_",
     ["region aetherworks at siege"], "region 3's Lockdown Siege (starts at the siege)"),
    (r"gate_siege|siege_lane|siege_offers",
     ["region gloamfen at siege", "region aetherworks at siege"], "the shared gate siege (both regions' sieges)"),
    (r"specimen_zero",
     ["region aetherworks at boss"], "the Crucible's boss Specimen Zero (starts at the lift's landing)"),
    (r"zenith_sovereign|zenith_lance|orbit_move|crown_pull",
     ["region skyreach at orrery"], "the Zenith Sovereign (fought in the Orrery Citadel's arena from the attuned waystone)"),
    (r"astrarch|starfall_move|star_crater|constellation_lines|comet_charge|boss_move",
     ["region skyreach at star"], "the Starfall Sanctum's Royal the Astrarch and the Royal move kit (starts at the sanctum)"),
    (r"patient_nine",
     ["region aetherworks at dungeon"], "the Crucible's mini-boss Patient Nine (starts at the Crucible)"),
    (r"custodian",
     ["region aetherworks at dungeon"], "the Crucible's mini-boss the Custodian (starts at the Crucible)"),
    (r"aetherworks|crucible|robot_|sentry_line|prototype_module|overseer|(?<!camp_)drone|/lab_|lab_terminal",
     ["region aetherworks"], "region 3 (Aetherworks, the Crucible, robots; the Crucible has no --at start yet)"),
    (r"skyreach|dungeon_def|sanctum|orrery",
     ["region skyreach"], "region 4 (Skyreach field, its sanctums and the citadel; placeholder field until R4-13)"),
    (r"blightroot|thornwarden|gloam_matriarch|gloam_warmup|gloom_pool|ember_bloom|gloom.gdshader",
     ["region gloamfen at dungeon"], "region 2's dungeon, Blightroot Hollow and its bosses (starts at its door)"),
    (r"/rot_|bare_mark|heart_sweep",
     ["region gloamfen at siege"], "region 2's siege (rot caches, sacs, the Blightheart)"),
    (r"gloamfen|blight(?!well)|gloam_",
     ["region gloamfen"], "region 2 (Gloamfen field and everything after it)"),
    (r"spire_leviathan|floor_hazard|hazard_surface|elite_traits",
     ["spire", "late"], "the Leviathan, floor hazards or elite traits: the Spire run and the late phases"),
    (r"forge|masterwork|evolution|evolve|save_service|player_progress|difficulty|status_effects|"
     r"knock_?out|respawn",
     ["late"], "forge, evolution, save, Hard, elite traits or statuses (the phases after the Spire)"),
    (r"dungeon_door",   # the field walks through the door; --spire goes straight in
     ["smoke"], "the dungeon door (the quick run walks through it)"),
    (r"drowned_spire|spire_kit|sluiceguard|crown_chamber|water_tornado|spout_pup|dungeon_|ambush_room|"
     r"tile_layout|trial|secret|puzzle|boss_uniques",
     ["spire"], "the Spire, its bosses or the dungeon framework"),
    (r"scripts/enemies/",   # shared enemy code: field packs, the Spire and the late trait/guard phases
     ["smoke", "spire"], "shared enemy code (field and Spire)"),
]
R1 = ("smoke", "spire", "late")
# Shared number and data tables almost every step touches: they take the run of the other files changed
# with them (a region-3 enemy's profile row needs that region's run, not the Spire's). Alone they fall
# back to the run given here. Balance changes still get the balance tools (skill balance-pass).
NEUTRAL = {"scripts/core/tuning.gd": "spire", "scripts/core/enums.gd": "smoke",
           "scripts/enemies/enemy_profiles.gd": "spire", "scripts/enemies/encounter.gd": "spire",
           "scripts/content/slice_content.gd": "smoke"}


def changed_files():
    out = set()
    for cmd in (["git", "diff", "--name-only", "origin/main...HEAD"], ["git", "diff", "--name-only", "HEAD"],
                ["git", "ls-files", "--others", "--exclude-standard"]):
        r = subprocess.run(cmd, capture_output=True, text=True, timeout=20)
        if r.returncode == 0:
            out.update(l for l in r.stdout.splitlines() if l.strip())
    return out


def classify(f):
    """(runs, why) for one file: [] for files the unit tests cover alone."""
    if f.endswith((".md", ".uid", ".import")) or f.startswith(CHEAP):
        return [], "docs, tools or unit tests"
    if f.startswith(("scenes/title", "scripts/ui/title")):
        return ["smoke"], "title screen (the title bot runs with --smoke)"
    if not f.startswith(GAME):
        return [], "not game code"
    if f in NEUTRAL:
        return [NEUTRAL[f]], "shared table: follows the other files changed (alone: --%s)" % NEUTRAL[f]
    for pat, runs, why in RULES:
        if re.search(pat, f, re.I):
            return runs, why
    return ["smoke"], "camp, field, menus, HUD, items or the player"


def needed_runs(files):
    """The narrowest set of runs that covers these files, e.g. ["--spire"], ["--split", "--region gloamfen"]."""
    need = set()
    for f in files:
        if f not in NEUTRAL:
            need.update(classify(f)[0])
    if not need:   # only shared tables (or nothing) changed
        need = {NEUTRAL[f] for f in files if f in NEUTRAL}
    r1 = [r for r in R1 if r in need]
    runs = ["split"] if len(r1) >= 2 else r1
    starts = {}   # region key -> start points ("" = the whole route)
    for r in need:
        if r.startswith("region"):
            parts = r.split()
            starts.setdefault(parts[1], set()).add(parts[3] if len(parts) > 3 else "")
    for key in sorted(starts):
        at = starts[key]
        # Two parts, or a part and the whole: the whole route plays them all.
        runs.append("region %s --at %s" % (key, next(iter(at))) if len(at) == 1 and "" not in at
                    else "region " + key)
    return ["--" + r for r in runs]


def infra_files(files):
    return sorted(f for f in files if f.startswith(INFRA))


# (files, expected runs): `python3 tools/sh/scope.py --test` checks the table still says these.
CASES = [
    (["scripts/enemies/lode_warden.gd", "scripts/deep/deep_dungeon.gd", "scripts/core/tuning.gd"], ["--smoke"]),
    (["scripts/world/under/tide_locks.gd", "scripts/enemies/tolmarrow.gd"], ["--region saltmere --at below"]),
    (["scripts/world/under/rootways.gd", "scripts/enemies/bellwether.gd"], ["--region gloamfen --at below"]),
    (["scripts/world/under/unseen_bridge.gd", "scripts/enemies/vesper.gd"], ["--region skyreach --at below"]),
    (["scripts/world/under/hammer_line.gd", "scripts/enemies/klaxon.gd"], ["--region aetherworks --at below"]),
    (["scripts/economy/shardkeeper.gd"], ["--smoke"]),            # "shard" is not "hard"
    (["scripts/world/puzzles/puzzle_save.gd"], ["--spire"]),
    (["scripts/core/save_service.gd"], ["--late"]),
    (["scripts/core/tuning.gd"], ["--spire"]),
    (["scripts/core/tuning.gd", "scripts/economy/shop.gd"], ["--smoke"]),
    (["scripts/core/tuning.gd", "scripts/enemies/robot_rules.gd"], ["--region aetherworks"]),
    (["scripts/enemies/gloam_matriarch.gd", "scripts/world/gloom_pool.gd", "scripts/world/ember_bloom.gd", "scripts/visuals/gloam_warmup.gd"], ["--region gloamfen --at dungeon"]),
    (["scripts/world/blightroot_hollow.gd", "scripts/world/floor_hazard.gd"], ["--split", "--region gloamfen --at dungeon"]),
    (["scripts/world/blightroot_courses.gd", "scripts/enemies/thornwarden.gd"], ["--region gloamfen --at dungeon"]),
    (["scripts/world/rot_heart.gd"], ["--region gloamfen --at siege"]),
    (["scripts/world/rot_cache.gd", "scripts/world/blightroot_hollow.gd"], ["--region gloamfen"]),
    (["scripts/world/gloamfen_field.gd"], ["--region gloamfen"]),
    (["scripts/world/gloamfen_field.gd", "scripts/world/blightroot_hollow.gd"], ["--region gloamfen"]),
    (["scripts/world/gate_siege.gd"], ["--region aetherworks --at siege", "--region gloamfen --at siege"]),
    (["scripts/world/lockdown_pods.gd"], ["--region aetherworks --at siege"]),
    (["scripts/world/crucible.gd"], ["--region aetherworks"]),
    (["scripts/enemies/specimen_zero.gd"], ["--region aetherworks --at boss"]),
    (["scripts/enemies/astrarch.gd"], ["--region skyreach --at star"]),
    (["scripts/enemies/zenith_sovereign.gd"], ["--region skyreach --at orrery"]),
    (["scripts/enemies/patient_nine.gd"], ["--region aetherworks --at dungeon"]),
    (["scripts/enemies/custodian.gd"], ["--region aetherworks --at dungeon"]),
    (["scripts/enemies/spire_leviathan.gd"], ["--split"]),
    (["scripts/world/drowned_spire.gd"], ["--spire"]),
    (["scripts/items/masterwork.gd", "scripts/creature/evolution_service.gd"], ["--late"]),
    (["scripts/world/saltmere_flats.gd", "scripts/world/drowned_spire.gd"], ["--split"]),
    (["docs/gdd/09-balance.md", "tools/sh/scope.py"], []),
    (["scripts/enemies/enemy.gd"], ["--split"]),
    (["scripts/enemies/elite_traits.gd"], ["--split"]),
    (["scripts/world/dungeon_door.gd"], ["--smoke"]),
    (["scripts/world/blightwell.gd"], ["--smoke"]),   # the camp's corruption device, not region 2
    (["scripts/items/boss_uniques.gd"], ["--spire"]),
]
SMOKE_BOT = "tests/smoke_arena.gd"
MODE_LISTS = ("QUICK_CHECKS", "SPIRE_CHECKS", "LATE_CHECKS", "FULL_ONLY_CHECKS")


def orphan_checks(path=SMOKE_BOT):
    """Report keys of the bot's `checks` dict that no mode lists: they would only ever show in --full."""
    s = open(path, encoding="utf-8").read()
    listed = set()
    for name in MODE_LISTS:
        a = s.index("const %s := [" % name)
        listed.update(re.findall(r'"([^"]+)"', s[a:s.index("]", a)]))
    a = s.index("\tvar checks := {")
    keys = re.findall(r'^\t\t"([^"%]+)"', s[a:s.index("\n\t}\n", a)], re.M)
    return [k for k in keys if k not in listed and not k.startswith("arsenal:")]


def selftest():
    bad = [(f, want, needed_runs(f)) for f, want in CASES if needed_runs(f) != want]
    for f, want, got in bad:
        print("FAIL %s: want %s, got %s" % (f, want, got))
    orphans = orphan_checks()
    for k in orphans:
        print("FAIL bot check in no mode's list (add it to one in %s): %s" % (SMOKE_BOT, k))
    print("scope.py: %d cases, %d failures; %d orphan bot checks" % (len(CASES), len(bad), len(orphans)))
    return 1 if bad or orphans else 0


def main():
    if sys.argv[1:] == ["--test"]:
        sys.exit(selftest())
    files = set(sys.argv[1:]) or changed_files()
    runs = needed_runs(files)
    print("\n".join(runs) if runs else "unit tests only (tools/sh/check.sh)")
    infra = infra_files(files)
    if infra:
        print("(bot or check scripts changed: %s; run the bot mode they belong to once)" % ", ".join(infra[:4]))
    for f in sorted(files):
        r, why = classify(f)
        if r:
            print("  %-48s %-30s %s" % (f[:48], " ".join("--" + x.replace(" at ", " --at ") for x in r), why))


if __name__ == "__main__":
    main()
