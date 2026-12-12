extends RefCounted
## Generates stable route identifiers per transport category.
## Letter pools are supplied by game configuration so category allocations stay data-driven.

var _letter_pools: Dictionary = {}
var _next_index_by_mode: Dictionary = {}
var _released_ids_by_mode: Dictionary = {}

func configure_default_letter_pools() -> void:
	configure_letter_pools({
		"walk": ["A", "B", "C", "D", "E"],
		"motorcycle": ["F", "G", "H", "I", "J"],
		"taxi": ["K", "L", "M", "N", "O"],
		"bus": ["P", "Q", "R", "S", "T"],
		"truck": ["U", "V", "W", "X", "Y", "Z"]
	})

func configure_letter_pools(pools: Dictionary) -> void:
	_letter_pools = pools.duplicate(true)
	for mode in _letter_pools:
		if not _next_index_by_mode.has(mode):
			_next_index_by_mode[mode] = 0
		if not _released_ids_by_mode.has(mode):
			_released_ids_by_mode[mode] = []

func create_route_id(mode: String) -> String:
	if not _letter_pools.has(mode):
		return ""
	var letters: Array = _letter_pools[mode]
	if letters.is_empty():
		return ""
	var released: Array = _released_ids_by_mode.get(mode, [])
	if not released.is_empty():
		var reused_id: String = str(released.pop_front())
		_released_ids_by_mode[mode] = released
		return reused_id

	var sequence_index: int = int(_next_index_by_mode.get(mode, 0))
	var letter_index: int = int(sequence_index / 10) % letters.size()
	var number_block: int = int(sequence_index / (10 * letters.size())) * 10
	var number_in_block: int = sequence_index % 10
	var route_id := str(letters[letter_index]) + str(number_block + number_in_block + 1)
	_next_index_by_mode[mode] = sequence_index + 1
	return route_id

func release_route_id(mode: String, route_id: String) -> void:
	if not _released_ids_by_mode.has(mode):
		_released_ids_by_mode[mode] = []
	var released: Array = _released_ids_by_mode[mode]
	if not released.has(route_id):
		released.append(route_id)
	_released_ids_by_mode[mode] = released
