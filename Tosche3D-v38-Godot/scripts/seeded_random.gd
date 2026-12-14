# Seeded random (from Codex's js/seeded-random.js), giving the same numbers as
# Codex's version. seed_from([3, "2026-12-13"]) hashes the parts (FNV-1a over
# their JSON text; 3 and "3" differ). SeededRandom.new(seed) is a Mulberry32
# generator: the same seed and calls always give the same results.
# It reads no clock and writes no save. Nothing in the game uses it yet;
# Codex added it as groundwork too.
extends RefCounted

const MASK := 0xFFFFFFFF

var state := 0


func _init(seed_value: int = 0) -> void:
	state = seed_value & MASK


# 32-bit multiply, like JavaScript's Math.imul (kept unsigned here).
static func imul(a: int, b: int) -> int:
	a &= MASK
	b &= MASK
	return (a * (b & 0xFFFF) + (((a * (b >> 16)) & 0xFFFF) << 16)) & MASK


static func seed_from(parts: Array) -> int:
	var text := JSON.stringify(parts)
	var h := 0x811c9dc5
	for i in text.length():
		h = imul(h ^ text.unicode_at(i), 0x01000193)
	return h


# 0 <= result < 1
func next() -> float:
	state = (state + 0x6d2b79f5) & MASK
	var t := imul(state ^ (state >> 15), state | 1)
	t ^= (t + imul(t ^ (t >> 7), t | 61)) & MASK
	return float((t ^ (t >> 14)) & MASK) / 4294967296.0


# A whole number from min_value to max_value, both included.
func int_between(min_value: int, max_value: int) -> int:
	return min_value + int(floor(next() * (max_value - min_value + 1)))


func pick(list: Array):
	return null if list.is_empty() else list[int_between(0, list.size() - 1)]


# A shuffled copy (Fisher-Yates); the original is left alone.
func shuffle(list: Array) -> Array:
	var copy := list.duplicate()
	for i in range(copy.size() - 1, 0, -1):
		var j := int_between(0, i)
		var swap = copy[i]
		copy[i] = copy[j]
		copy[j] = swap
	return copy
