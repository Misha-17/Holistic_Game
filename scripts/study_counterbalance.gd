class_name StudyCounterbalance
extends RefCounted

# Level order (Anja Gampe, 19.11): Levels 3-5 in all 3! = 6 orders, fully
# balanced (use each order once in every 6 groups); Levels 1-2 always first as
# the low-load baseline and Level 6 always last. Values are campaign indices
# (Level 3 = index 2).
const ORDERS := [
	[2, 3, 4], # Order 1: L3, L4, L5
	[2, 4, 3], # Order 2: L3, L5, L4
	[3, 2, 4], # Order 3: L4, L3, L5
	[3, 4, 2], # Order 4: L4, L5, L3
	[4, 2, 3], # Order 5: L5, L3, L4
	[4, 3, 2], # Order 6: L5, L4, L3
]

## Campaign indices in playing order, Level 1 to Level 6.
static func shift_sequence(order_index: int) -> Array[int]:
	var perm: Array = ORDERS[posmod(order_index, ORDERS.size())]
	return [0, 1, int(perm[0]), int(perm[1]), int(perm[2]), 5]

## The same order as level numbers, e.g. [1, 2, 4, 3, 5, 6].
static func level_numbers(order_index: int) -> Array[int]:
	var numbers: Array[int] = []
	for index in shift_sequence(order_index): numbers.append(index + 1)
	return numbers

## The level after `current_shift` in this order; the practice level leads to
## Level 1; -1 after Level 6.
static func next_shift(current_shift: int, order_index: int) -> int:
	if current_shift == BeaconCampaign.PRACTICE_INDEX: return 0
	var seq := shift_sequence(order_index)
	var pos := seq.find(current_shift)
	return seq[pos + 1] if pos >= 0 and pos + 1 < seq.size() else -1

static func label(order_index: int) -> String:
	var n := level_numbers(order_index)
	return "LEVEL ORDER %d OF 6:  %d-%d-%d-%d-%d-%d" % [posmod(order_index, ORDERS.size()) + 1, n[0], n[1], n[2], n[3], n[4], n[5]]
