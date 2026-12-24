extends RefCounted
class_name HVHero

## Player state: HP/ATK/XP/level/gold/inventory/equipment.

const GFX := preload("res://src/gfx.gd")
const ITEMS := preload("res://src/gdata.gd").ITEMS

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

func xp_needed() -> int:
	return int(30.0 * pow(1.35, level - 1))

func atk_total() -> int:
	var w: int = ITEMS.get(weapon, {}).get("atk", 0)
	return base_atk + w

func def_total() -> int:
	return ITEMS.get(armor, {}).get("def", 0)

func strike() -> int:
	return atk_total() + (1 + randi() % 4)

func take_damage(n: int) -> void:
	hp = maxi(0, hp - n)

func heal(n: int) -> void:
	hp = mini(max_hp, hp + n)

func add_xp(n: int) -> Array:
	# returns number of levels gained
	xp += n
	var gained := 0
	while xp >= xp_needed():
		xp -= xp_needed()
		level += 1
		gained += 1
		max_hp += 7
		base_atk += 1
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

func to_dict() -> Dictionary:
	return {"level": level, "xp": xp, "max_hp": max_hp, "hp": hp, "base_atk": base_atk,
		"gold": gold, "weapon": weapon, "armor": armor, "items": items.duplicate()}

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
	focus_pending = false
