extends RefCounted
class_name HVHero

## Player state: HP/MP/ATK/XP/level/gold/inventory/equipment/spells/status.
## Pure data + rules; battle.gd and main.gd read from it.

const GFX := preload("res://src/gfx.gd")
const GDATA := preload("res://src/gdata.gd")
const ITEMS := preload("res://src/gdata.gd").ITEMS
const SPELLS := preload("res://src/gdata.gd").SPELLS

var level := 1
var xp := 0
var max_hp := 30
var hp := 30
var base_atk := 5
var gold := 0
var weapon := "wood_sword"
var armor := ""
var items := {"potion": 1}
var focus_pending := false
var mp := 8
var max_mp := 8
var spells: Array = []            # known spell ids
var statuses := {}                # name -> turns left
var potions_used := 0             # per-battle, reset by battle
var ng := 0                       # New Game+ cycles (0 = normal)
var achievements := {}            # id -> true (persisted)

func xp_needed() -> int:
	return int(30.0 * pow(1.35, level - 1))

func atk_total() -> int:
	var w: int = ITEMS.get(weapon, {}).get("atk", 0)
	return base_atk + w

func def_total() -> int:
	return ITEMS.get(armor, {}).get("def", 0)

func crit_chance() -> float:
	var c := 0.08
	c += float(ITEMS.get(weapon, {}).get("crit", 0.0))
	c += float(ITEMS.get(armor, {}).get("crit", 0.0))
	return minf(c, 0.6)

func strike() -> int:
	return atk_total() + (1 + randi() % 4)

## Returns [damage, is_crit] so battle can show the roll and a CRIT popup.
func strike_roll(bonus := 1.0) -> Array:
	var dmg := int(float(strike()) * bonus)
	var crit: bool = randf() < crit_chance()
	if crit:
		dmg = int(float(dmg) * 1.8)
	return [maxi(1, dmg), crit]

func spell_power(id: String) -> float:
	var s: Dictionary = SPELLS.get(id, {})
	var p: float = float(s.get("power", 1.0))
	if s.get("kind", "") == "damage" or s.get("kind", "") == "pierce":
		p = p * (1.0 + 0.04 * float(level - 1))
	if ng > 0:
		p *= float(GDATA.NGPLUS.get("spell_bonus", 1.25))
	return p

func spell_damage(id: String) -> int:
	var s: Dictionary = SPELLS.get(id, {})
	var base := float(atk_total()) + float(level) * 1.5
	var dmg := int(base * spell_power(id))
	return maxi(1, dmg)

func spell_heal(id: String) -> int:
	var s: Dictionary = SPELLS.get(id, {})
	return int(spell_power(id))

func know_spell(id: String) -> bool:
	return id in spells

## Unlock all spells (Blade of Dawn awakening). Returns how many were newly learned.
func learn_all_spells() -> int:
	var n := 0
	for id in SPELLS.keys():
		if not know_spell(id):
			spells.append(id)
			n += 1
	return n

func spend_mp(n: int) -> bool:
	if mp < n:
		return false
	mp -= n
	return true

func restore_mp(n: int) -> void:
	mp = mini(max_mp, mp + n)

func apply_status(name: String) -> void:
	var s: Dictionary = GDATA.STATUSES.get(name, {})
	if s.is_empty():
		return
	statuses[name] = maxi(int(statuses.get(name, 0)), int(s.get("turns", 1)))

func has_status(name: String) -> bool:
	return int(statuses.get(name, 0)) > 0

func cure_status(name: String) -> bool:
	if statuses.has(name):
		statuses.erase(name)
		return true
	return false

func take_damage(n: int) -> void:
	hp = maxi(0, hp - n)

func heal(n: int) -> void:
	hp = mini(max_hp, hp + n)

func add_xp(n: int) -> Array:
	# returns [levels gained]
	var gain: int = n
	if ng > 0:
		gain = int(float(gain) * float(GDATA.NGPLUS.get("xp_mult", 1.5)))
	xp += gain
	var gained := 0
	while xp >= xp_needed():
		xp -= xp_needed()
		level += 1
		gained += 1
		max_hp += 7
		base_atk += 1
		max_mp += 3
		mp = max_mp
		hp = mini(max_hp, hp + 12)
	return [gained]

func add_gold(n: int) -> void:
	gold = maxi(0, gold + n)

func add_item(id: String, count: int = 1) -> void:
	items[id] = int(items.get(id, 0)) + count

func count_item(id: String) -> int:
	return int(items.get(id, 0))

func consume(id: String) -> bool:
	if count_item(id) <= 0:
		return false
	items[id] = count_item(id) - 1
	return true

func equip(id: String) -> bool:
	var d: Dictionary = ITEMS.get(id, {})
	if d.is_empty():
		return false
	if d.has("atk"):
		var old := weapon
		weapon = id
		if old != "" and old != id:
			add_item(old)
		consume(id)
		return true
	if d.has("def"):
		var old2 := armor
		armor = id
		if old2 != "" and old2 != id:
			add_item(old2)
		consume(id)
		return true
	return false

func full_heal() -> void:
	hp = max_hp

func reset_battle_state() -> void:
	potions_used = 0
	focus_pending = false
	statuses = {}

func to_dict() -> Dictionary:
	return {"level": level, "xp": xp, "max_hp": max_hp, "hp": hp, "base_atk": base_atk,
		"gold": gold, "weapon": weapon, "armor": armor, "items": items.duplicate(),
		"mp": mp, "max_mp": max_mp, "spells": spells.duplicate(), "ng": ng}

func from_dict(d: Dictionary) -> void:
	level = int(d.get("level", 1))
	xp = int(d.get("xp", 0))
	max_hp = int(d.get("max_hp", 30))
	hp = int(d.get("hp", max_hp))
	base_atk = int(d.get("base_atk", 5))
	gold = int(d.get("gold", 0))
	weapon = String(d.get("weapon", "wood_sword"))
	armor = String(d.get("armor", ""))
	items = (d.get("items", {}) as Dictionary).duplicate()
	max_mp = int(d.get("max_mp", 8))
	mp = int(d.get("mp", max_mp))
	spells = (d.get("spells", []) as Array).duplicate()
	ng = int(d.get("ng", 0))
	focus_pending = false
	statuses = {}

## New Game+ hero: keeps gear/level, gains NG+ multipliers for the next run.
func start_ng_plus(prev: HVHero) -> void:
	ng = prev.ng + 1
	level = prev.level
	xp = 0
	max_hp = int(float(prev.max_hp) * float(GDATA.NGPLUS.get("hp_mult", 1.6)))
	hp = max_hp
	base_atk = int(float(prev.base_atk) * float(GDATA.NGPLUS.get("atk_mult", 1.4)))
	gold = prev.gold
	weapon = prev.weapon
	armor = prev.armor
	items = prev.items.duplicate()
	max_mp = prev.max_mp + 4
	mp = max_mp
	spells = prev.spells.duplicate()
	achievements = prev.achievements.duplicate()
	statuses = {}
	focus_pending = false
	potions_used = 0
