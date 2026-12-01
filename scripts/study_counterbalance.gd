class_name StudyCounterbalance
extends RefCounted

# Fully balanced counterbalancing for Levels 3-5 (all 3! = 6 permutations),
# with Levels 1-2 first as baseline and Level 6 always played last (Anja, Nov 2026).
const ORDERS := [
	[2, 3, 4], # Order 1: L3 -> L4 -> L5
	[2, 4, 3], # Order 2: L3 -> L5 -> L4
	[3, 2, 4], # Order 3: L4 -> L3 -> L5
	[3, 4, 2], # Order 4: L4 -> L5 -> L3
	[4, 2, 3], # Order 5: L5 -> L3 -> L4
	[4, 3, 2], # Order 6: L5 -> L4 -> L3
]

static func shift_sequence(order_index: int) -> Array[int]:
	var perm: Array = ORDERS[posmod(order_index, ORDERS.size())]
	return [0, 1, int(perm[0]), int(perm[1]), int(perm[2]), 5]

static func next_shift(current_shift: int, order_index: int) -> int:
	if current_shift == 6: return 0
	var seq := shift_sequence(order_index)
	var pos := seq.find(current_shift)
	return seq[pos + 1] if pos >= 0 and pos + 1 < seq.size() else -1

static func label(order_index: int) -> String:
	var idx := posmod(order_index, ORDERS.size())
	var p: Array = ORDERS[idx]
	return "ORDER %d/6: L1-2 -> L%d-L%d-L%d -> L6" % [idx + 1, int(p[0]) + 1, int(p[1]) + 1, int(p[2]) + 1]
