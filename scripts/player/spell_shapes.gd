class_name SpellShapes
extends RefCounted
## Step 548 (GDD 05): how the learned spells land. PlayerController._release_spell hands over the shapes it doesn't do itself.
## `big` is how much further a charged one reaches (1 = not charged). What stays on the ground is a SpellZone.


static func release(p: PlayerController, s: SpellDef, boost: float, big: float, mp_at: float) -> void:
	match s.shape:
		SpellDef.Shape.CHAIN:
			_chain(p, s, boost, big, mp_at)
		SpellDef.Shape.CLOUD, SpellDef.Shape.STAR:
			var at := spot(p, s)
			p._cast_sound(s, at)
			SpellFx.cast_flash(p.get_parent(), p.global_position + Vector3(0, 1.0, 0) + p.forward() * 0.6, s.element, SpellFx.weight(s))
			SpellZone.lay(p, s, at, big, boost, mp_at)
		SpellDef.Shape.MEND_ZONE:
			p._cast_sound(s)
			var zone := SpellZone.lay(p, s, Vector3(p.global_position.x, p._ground_y(p.global_position), p.global_position.z))
			zone.heal = mend_worth(p, s) * Tuning.RING_OF_MEND / s.duration
			_trains(p, s)
		SpellDef.Shape.WARD:
			p.raise_ward(mend_worth(p, s) * Tuning.WARD_OF_MEND, s.duration)
			p._utility_fx(s)
			p.popup_text("%s %d" % [s.display_name, roundi(p.barrier)], s.color)
			_trains(p, s)
		SpellDef.Shape.HOWL:
			p._utility_fx(s)
			SpellFx.howl(p.get_parent(), p.global_position, s.radius, s.color)
			for e in enemies(p):
				if flat(e.global_position - p.global_position).length() <= s.radius + e.hit_radius():
					p.inflict(e, s.status, 0.0, false, true, s.duration)


## A Minor Mend cast now, before bonuses to healing you get: what Mending Ring and Stoneward are measured in.
static func mend_worth(p: PlayerController, s: SpellDef) -> float:
	var like := s.power if s.power > 0.0 else Tuning.SPELL_MEND_POWER
	var d := SpellDef.new()
	d.power = like
	return SpellCaster.heal_amount(d, p.stats.wisdom, p.progress.tech.get_tech(Enums.WeaponType.CAST), p.stats.hp) * (1.0 + p.progress.equipment.focus())


static func _trains(p: PlayerController, s: SpellDef) -> void:
	p.progress.tech.add_hit(Enums.WeaponType.CAST, p.form.trains_spell(s), p.progress.level, p.progress.level, false, p.progress.mode)


static func flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)


## Every enemy a spell can touch right now.
static func enemies(p: PlayerController) -> Array[Combatant]:
	var out: Array[Combatant] = []
	for e in p.get_tree().get_nodes_in_group("enemies"):
		var c := e as Combatant
		if c != null and not c.is_dead() and c.hit_radius() >= 0.0:
			out.append(c)
	return out


## Who the spell goes to: the enemy in its reach nearest to where you face (or aim) that no wall hides. Null if there is none.
## The spell's own reach, not the weapon's, which is what soft aim uses.
static func target(p: PlayerController, s: SpellDef) -> Combatant:
	var way := p._aim_vector() if p._aim_on else p.forward()
	var best: Combatant = null
	var best_score := INF
	for c in enemies(p):
		var to := flat(c.global_position - p.global_position)
		if to.length() - c.hit_radius() > s.range:
			continue
		var off := rad_to_deg(way.angle_to(to.normalized())) if to.length() > 0.8 else 0.0
		var score := off + to.length() * 2.0   # of two in front of you, the nearer
		if off <= Tuning.SPELL_SEEK_DEG and score < best_score and sees(p, p.global_position, c.global_position):
			best = c
			best_score = score
	return best


static func sees(p: PlayerController, from: Vector3, to: Vector3) -> bool:
	return not Projectile.blocked(p.get_world_3d(), from + Vector3(0, 1.0, 0), to + Vector3(0, 1.0, 0))


## Where a ground spell lands: under its target, else 5 m ahead, or short of the wall in the way.
static func spot(p: PlayerController, s: SpellDef) -> Vector3:
	var c := target(p, s)
	var at := c.global_position if c != null else p.global_position + p.forward() * minf(s.range, 5.0)
	if c == null:
		var up := Vector3(0, 1.0, 0)
		var wall := Projectile.first_wall(p.get_world_3d(), p.global_position + up, at + up)
		if wall != Vector3.INF:
			at = p.global_position + p.forward() * maxf(flat(wall - p.global_position).length() - 0.5, 0.0)
	return Vector3(at.x, p._ground_y(at), at.z)


## The enemies Chain Spark runs through, in order: the first by aim, then always the nearest one it hasn't touched, around no corners.
static func chain(p: PlayerController, s: SpellDef, big: float = 1.0) -> Array[Combatant]:
	var out: Array[Combatant] = []
	var at := target(p, s)
	var most := Tuning.CHAIN_TARGETS + (2 if big > 1.0 else 0)
	while at != null and out.size() < most:
		out.append(at)
		var next: Combatant = null
		var near := INF
		for c in enemies(p):
			var d := flat(c.global_position - at.global_position).length()
			if not out.has(c) and d - c.hit_radius() <= s.radius * big and d < near and sees(p, at.global_position, c.global_position):
				next = c
				near = d
		at = next
	return out


static func _chain(p: PlayerController, s: SpellDef, boost: float, big: float, mp_at: float) -> void:
	p._cast_sound(s)
	var hand := p.global_position + Vector3(0, 1.0, 0) + p.forward() * 0.6
	SpellFx.cast_flash(p.get_parent(), hand, s.element, SpellFx.weight(s))
	var line := chain(p, s, big)
	var pts: Array = [hand]
	for c in line:
		pts.append(c.global_position + Vector3(0, 0.9, 0))
	if line.is_empty():   # nobody there: it dies in the air
		pts.append(hand + p.forward() * 4.0 + Vector3(0, 0.3, 0))
	SpellFx.chain(p.get_parent(), pts, s.element, big)
	for c in line:
		if is_instance_valid(c) and not c.is_dead():
			p.spell_strike(c, s, boost, false, mp_at)
			ShotBreak.in_radius(p.get_tree(), c.global_position, 0.8)
		boost *= Tuning.CHAIN_FALLOFF
