extends RefCounted

enum { PISTOL, MAGNUM, TITAN, KNIFE, AK, HEAVY, SAW }
enum { RATE, DAMAGE, IMPACT, AMMO }
enum { NORMAL, PIERCING, EXPLOSIVE }

const GUNS := [PISTOL, MAGNUM, TITAN, AK, HEAVY, SAW]
const NAMES := ["9 mm service pistol", ".500 Magnum", "5000 Magnum", "Knife", "AK-47", "AK-47 .50", "M249"]
const TYPES := ["Normal", "Piercing", "Explosive"]
const STATS := ["Fire rate", "Damage", "Impact", "Ammunition"]
const CAPACITY := [15, 5, 5, 0, 30, 12, 200]
const RATES := [6.25, 2.44, 2.44, 0.0, 10.0, 6.0, 12.5]
const RELOAD := [1.36, 2.06, 2.06, 0.0, 1.78, 2.15, 3.36]
const AIM_TIME := [0.15, 0.24, 0.29, 0.0, 0.23, 0.32, 0.42]
const KICK := [0.054, 0.176, 0.32, 0.0, 0.073, 0.135, 0.065]
const POWER := [19.0, 47.0, 58.0, 0.0, 28.0, 53.0, 25.0]
const FORCE := [12.5, 83.0, 830.0, 0.0, 27.0, 125.0, 24.0]
const PASSES := [
	[1, 1, 1, 1, 1, 2], [3, 4, 4, 4, 4, 5], [11, 12, 13, 14, 15, 16], [],
	[2, 2, 2, 2, 2, 3], [4, 5, 5, 5, 6, 6], [2, 2, 2, 2, 2, 2]
]
const RADIUS := [
	[0.46, 0.49, 0.52, 0.54, 0.56, 0.58], [0.87, 0.93, 0.98, 1.02, 1.06, 1.10],
	[1.88, 2.00, 2.10, 2.20, 2.29, 2.37], [], [0.60, 0.64, 0.67, 0.70, 0.73, 0.76],
	[1.00, 1.06, 1.12, 1.17, 1.22, 1.26], [0.58, 0.61, 0.65, 0.67, 0.70, 0.73]
]

var levels: Array[Array] = []
var rounds: Array = []
var ready_at: Array[float] = []

func _init() -> void:
	for slot in NAMES.size():
		levels.append([0, 0, 0, NORMAL])
	refill()

func refill() -> void:
	rounds = CAPACITY.duplicate()
	ready_at.assign([0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0])

func reset(slot: int) -> void:
	levels[slot] = [0, 0, 0, NORMAL]

func adjust(slot: int, stat: int, direction: int) -> void:
	levels[slot][stat] = clampi(levels[slot][stat] + direction, 0, 2 if stat == AMMO else 5)

func mult(slot: int, stat: int) -> float:
	return 1.0 + 0.2 * levels[slot][stat]

func rate(slot: int) -> float:
	return RATES[slot] * mult(slot, RATE)

func damage(slot: int) -> float:
	return POWER[slot] * mult(slot, DAMAGE)

func force(slot: int) -> float:
	return FORCE[slot] * mult(slot, IMPACT)

func ammo(slot: int) -> int:
	return levels[slot][AMMO]

func passes(slot: int) -> int:
	return PASSES[slot][levels[slot][IMPACT]]

func radius(slot: int) -> float:
	return RADIUS[slot][levels[slot][IMPACT]]

func mode(slot: int) -> String:
	return "Automatic" if slot >= AK else "Single shot"
