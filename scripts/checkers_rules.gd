class_name CheckersRules
extends RefCounted

const EMPTY := 0
const RED_MAN := 1
const RED_KING := 2
const BLACK_MAN := -1
const BLACK_KING := -2

const RED := 1
const BLACK := -1

const BOARD_SIZE := 8

const DIAGONALS := [
	Vector2i(-1, -1),
	Vector2i(1, -1),
	Vector2i(-1, 1),
	Vector2i(1, 1)
]


static func create_initial_board() -> Array:
	var board: Array = []

	for row in range(BOARD_SIZE):
		var cells: Array = []
		for col in range(BOARD_SIZE):
			cells.append(EMPTY)
		board.append(cells)

	for row in range(3):
		for col in range(BOARD_SIZE):
			if (row + col) % 2 == 1:
				board[row][col] = BLACK_MAN

	for row in range(5, 8):
		for col in range(BOARD_SIZE):
			if (row + col) % 2 == 1:
				board[row][col] = RED_MAN

	return board


static func is_inside(position: Vector2i) -> bool:
	return (
		position.x >= 0
		and position.x < BOARD_SIZE
		and position.y >= 0
		and position.y < BOARD_SIZE
	)


static func side_of(piece: int) -> int:
	if piece > 0:
		return RED
	if piece < 0:
		return BLACK
	return EMPTY


static func is_king(piece: int) -> bool:
	return abs(piece) == RED_KING


static func is_man(piece: int) -> bool:
	return abs(piece) == RED_MAN


static func _directions_for_piece(piece: int) -> Array[Vector2i]:
	var directions: Array[Vector2i] = []

	if is_king(piece):
		directions.assign(DIAGONALS)
	elif piece == RED_MAN:
		directions.append(Vector2i(-1, -1))
		directions.append(Vector2i(1, -1))
	elif piece == BLACK_MAN:
		directions.append(Vector2i(-1, 1))
		directions.append(Vector2i(1, 1))

	return directions


static func _copy_board(board: Array) -> Array:
	return board.duplicate(true)


static func _is_promotion_row(piece: int, row: int) -> bool:
	return (
		(piece == RED_MAN and row == 0)
		or (piece == BLACK_MAN and row == 7)
	)


static func _make_move(
	start: Vector2i,
	path: Array,
	captures: Array
) -> Dictionary:
	return {
		"from": start,
		"path": path.duplicate(),
		"captures": captures.duplicate()
	}


static func _capture_sequences(
	board: Array,
	side: int,
	start: Vector2i,
	current: Vector2i,
	piece: int,
	path: Array,
	captures: Array,
	results: Array
) -> void:
	var extended := false

	for direction in _directions_for_piece(piece):
		var jumped := current + direction
		var landing := current + direction * 2

		if not is_inside(jumped) or not is_inside(landing):
			continue

		var target: int = board[jumped.y][jumped.x]

		if side_of(target) != -side:
			continue

		if board[landing.y][landing.x] != EMPTY:
			continue

		extended = true

		var next_board := _copy_board(board)
		next_board[current.y][current.x] = EMPTY
		next_board[jumped.y][jumped.x] = EMPTY
		next_board[landing.y][landing.x] = piece

		var next_path: Array = path.duplicate()
		next_path.append(landing)

		var next_captures: Array = captures.duplicate()
		next_captures.append(jumped)

		# In American Checkers, crowning during a jump
		# immediately ends that player's turn.
		if _is_promotion_row(piece, landing.y):
			results.append(
				_make_move(start, next_path, next_captures)
			)
		else:
			_capture_sequences(
				next_board,
				side,
				start,
				landing,
				piece,
				next_path,
				next_captures,
				results
			)

	if not extended and not path.is_empty():
		results.append(_make_move(start, path, captures))


static func get_legal_moves(board: Array, side: int) -> Array:
	var captures: Array = []

	for row in range(BOARD_SIZE):
		for col in range(BOARD_SIZE):
			var piece: int = board[row][col]

			if side_of(piece) != side:
				continue

			var position := Vector2i(col, row)

			_capture_sequences(
				board,
				side,
				position,
				position,
				piece,
				[],
				[],
				captures
			)

	if not captures.is_empty():
		return captures

	var moves: Array = []

	for row in range(BOARD_SIZE):
		for col in range(BOARD_SIZE):
			var piece: int = board[row][col]

			if side_of(piece) != side:
				continue

			var start := Vector2i(col, row)

			for direction in _directions_for_piece(piece):
				var destination := start + direction

				if not is_inside(destination):
					continue

				if board[destination.y][destination.x] != EMPTY:
					continue

				moves.append(
					_make_move(start, [destination], [])
				)

	return moves


static func apply_move(
	board: Array,
	move: Dictionary,
	side: int
) -> Array:
	var legal_moves := get_legal_moves(board, side)
	var verified_move: Dictionary = {}

	for legal_move in legal_moves:
		if (
			legal_move["from"] == move.get("from")
			and legal_move["path"] == move.get("path")
		):
			verified_move = legal_move
			break

	if verified_move.is_empty():
		return []

	var result := _copy_board(board)
	var start: Vector2i = verified_move["from"]
	var path: Array = verified_move["path"]
	var destination: Vector2i = path[path.size() - 1]

	var piece: int = result[start.y][start.x]
	result[start.y][start.x] = EMPTY

	for captured in verified_move["captures"]:
		result[captured.y][captured.x] = EMPTY

	if _is_promotion_row(piece, destination.y):
		piece = RED_KING if side == RED else BLACK_KING

	result[destination.y][destination.x] = piece

	return result


static func count_pieces(board: Array, side: int) -> int:
	var total := 0

	for row in range(BOARD_SIZE):
		for col in range(BOARD_SIZE):
			if side_of(board[row][col]) == side:
				total += 1

	return total


static func get_winner(board: Array, side_to_move: int) -> int:
	if count_pieces(board, side_to_move) == 0:
		return -side_to_move

	if get_legal_moves(board, side_to_move).is_empty():
		return -side_to_move

	return EMPTY
