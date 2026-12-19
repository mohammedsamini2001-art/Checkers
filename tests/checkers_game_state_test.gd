extends SceneTree

const Rules = preload("res://scripts/checkers_rules.gd")
const GameState = preload("res://scripts/checkers_game_state.gd")

var passed := 0
var failed := 0


func _initialize() -> void:
	test_initial_state()
	test_initial_legal_moves()
	test_valid_move()
	test_invalid_move()
	test_undo()
	test_multiple_undo()
	test_restart()
	test_win_detection()
	test_repetition_claim()
	test_invalid_repetition_claim()
	test_undo_restores_repetition_counts()
	test_no_progress_draw()
	test_no_progress_counter_updates()
	test_undo_restores_no_progress_counters()

	print("")
	print("=== GAME STATE TEST RESULTS ===")
	print("PASSED: ", passed)
	print("FAILED: ", failed)

	quit(1 if failed > 0 else 0)


func check(condition: bool, description: String) -> void:
	if condition:
		passed += 1
		print("PASS: ", description)
	else:
		failed += 1
		printerr("FAIL: ", description)


func empty_board() -> Array:
	var result: Array = []

	for row in range(8):
		var cells: Array = []
		for col in range(8):
			cells.append(Rules.EMPTY)
		result.append(cells)

	return result


func test_initial_state() -> void:
	var game = GameState.new()

	check(game.status == GameState.STATUS_PLAYING, "Initial status")
	check(game.side_to_move == Rules.RED, "Red starts")
	check(Rules.count_pieces(game.board, Rules.RED) == 12, "Initial red pieces")
	check(Rules.count_pieces(game.board, Rules.BLACK) == 12, "Initial black pieces")


func test_initial_legal_moves() -> void:
	var game = GameState.new()
	check(game.get_legal_moves().size() == 7, "Seven opening moves")


func test_valid_move() -> void:
	var game = GameState.new()
	var moves = game.get_legal_moves()

	var result = game.play_move(moves[0])

	check(result, "Valid move is accepted")
	check(game.side_to_move == Rules.BLACK, "Turn changes after move")
	check(game.move_history.size() == 1, "Move is recorded")


func test_invalid_move() -> void:
	var game = GameState.new()

	var invalid_move := {
		"from": Vector2i(0, 5),
		"path": [Vector2i(0, 4)],
		"captures": []
	}

	check(not game.play_move(invalid_move), "Invalid move is rejected")
	check(game.side_to_move == Rules.RED, "Invalid move preserves turn")
	check(game.move_history.is_empty(), "Invalid move is not recorded")


func test_undo() -> void:
	var game = GameState.new()
	var original_board = game.board.duplicate(true)
	var move = game.get_legal_moves()[0]

	check(game.play_move(move), "Move succeeds before undo")
	check(game.undo(), "Undo succeeds")
	check(game.board == original_board, "Undo restores board")
	check(game.side_to_move == Rules.RED, "Undo restores turn")
	check(game.move_history.is_empty(), "Undo removes move history")


func test_multiple_undo() -> void:
	var game = GameState.new()
	var original_board = game.board.duplicate(true)

	var red_moves = game.get_legal_moves()
	check(not red_moves.is_empty(), "Red has a move for multiple undo")

	if red_moves.is_empty():
		return

	check(game.play_move(red_moves[0]), "Red makes first move")

	var black_moves = game.get_legal_moves()
	check(not black_moves.is_empty(), "Black has a reply for multiple undo")

	if black_moves.is_empty():
		return

	check(game.play_move(black_moves[0]), "Black makes second move")
	check(game.move_history.size() == 2, "Two moves are recorded")

	check(game.undo(), "First undo succeeds")
	check(game.undo(), "Second undo succeeds")
	check(game.board == original_board, "Two undos restore original board")
	check(game.side_to_move == Rules.RED, "Two undos restore original turn")
	check(game.move_history.is_empty(), "Two undos clear move history")


func test_restart() -> void:
	var game = GameState.new()

	game.play_move(game.get_legal_moves()[0])
	game.restart()

	check(game.status == GameState.STATUS_PLAYING, "Restart restores playing status")
	check(game.side_to_move == Rules.RED, "Restart restores red turn")
	check(game.move_history.is_empty(), "Restart clears history")
	check(game.undo_stack.is_empty(), "Restart clears undo stack")
	check(Rules.count_pieces(game.board, Rules.RED) == 12, "Restart restores red pieces")
	check(Rules.count_pieces(game.board, Rules.BLACK) == 12, "Restart restores black pieces")


func test_win_detection() -> void:
	var game = GameState.new()

	game.board = empty_board()
	game.board[2][1] = Rules.RED_MAN
	game.board[1][2] = Rules.BLACK_MAN

	var moves = game.get_legal_moves()
	check(moves.size() == 1, "Final capture is available")

	if moves.size() == 1:
		check(game.play_move(moves[0]), "Final capture succeeds")
		check(game.status == GameState.STATUS_RED_WON, "Red win is detected")


func test_repetition_claim() -> void:
	var game = GameState.new()
	game.board = empty_board()
	game.board[0][1] = Rules.RED_KING
	game.board[7][6] = Rules.BLACK_KING

	var moves = game.get_legal_moves()
	check(not moves.is_empty(), "Repetition test has a legal move")
	if moves.is_empty():
		return

	var next_board = Rules.apply_move(game.board, moves[0], Rules.RED)
	var next_key = game._make_position_key(next_board, Rules.BLACK)
	game.position_counts[next_key] = 2

	check(game.can_claim_repetition(moves[0]), "Third occurrence can be claimed")
	check(game.claim_repetition_draw(moves[0]), "Repetition draw claim succeeds")
	check(
		game.status == GameState.STATUS_DRAW_REPETITION,
		"Repetition draw status is recorded"
	)


func test_invalid_repetition_claim() -> void:
	var game = GameState.new()
	game.board = empty_board()
	game.board[0][1] = Rules.RED_KING
	game.board[7][6] = Rules.BLACK_KING

	var moves = game.get_legal_moves()
	check(not moves.is_empty(), "Invalid repetition test has a legal move")
	if moves.is_empty():
		return

	check(not game.can_claim_repetition(moves[0]), "Unrepeated position cannot be claimed")
	check(not game.claim_repetition_draw(moves[0]), "Invalid repetition claim is rejected")
	check(game.status == GameState.STATUS_PLAYING, "Invalid claim leaves game playing")


func test_undo_restores_repetition_counts() -> void:
	var game = GameState.new()
	game.board = empty_board()
	game.board[0][1] = Rules.RED_KING
	game.board[7][6] = Rules.BLACK_KING
	game.position_counts.clear()
	game.position_counts[game._position_key()] = 1

	var moves = game.get_legal_moves()
	check(not moves.is_empty(), "Repetition undo test has a legal move")
	if moves.is_empty():
		return

	check(game.play_move(moves[0]), "Move succeeds before repetition undo")
	var next_key = game._position_key()
	check(int(game.position_counts.get(next_key, 0)) == 1, "New position is recorded")

	check(game.undo(), "Undo succeeds after repetition tracking")
	check(game.position_counts.size() == 1, "Undo removes the later position record")
	check(
		int(game.position_counts.get(game._position_key(), 0)) == 1,
		"Undo restores the original position count"
	)


func test_no_progress_draw() -> void:
	var game = GameState.new()

	game.no_progress_moves[Rules.RED] = GameState.NO_PROGRESS_LIMIT
	game.no_progress_moves[Rules.BLACK] = GameState.NO_PROGRESS_LIMIT

	check(game.can_claim_no_progress_draw(), "No-progress draw becomes claimable")
	check(game.claim_no_progress_draw(), "No-progress draw claim succeeds")
	check(game.status == GameState.STATUS_DRAW_NO_PROGRESS, "Draw status is recorded")

func test_no_progress_counter_updates() -> void:
	var game = GameState.new()
	game.board = empty_board()
	game.board[0][1] = Rules.RED_KING
	game.board[7][6] = Rules.BLACK_KING
	game.no_progress_moves[Rules.RED] = 3
	game.no_progress_moves[Rules.BLACK] = 3

	var red_moves = game.get_legal_moves()
	check(not red_moves.is_empty(), "Red king has a legal move")
	if red_moves.is_empty():
		return

	check(game.play_move(red_moves[0]), "Red king move succeeds")
	check(game.no_progress_moves[Rules.RED] == 4, "Red king counter increments")
	check(game.no_progress_moves[Rules.BLACK] == 3, "Black counter stays unchanged")

	var black_moves = game.get_legal_moves()
	check(not black_moves.is_empty(), "Black king has a legal move")
	if black_moves.is_empty():
		return

	check(game.play_move(black_moves[0]), "Black king move succeeds")
	check(game.no_progress_moves[Rules.BLACK] == 4, "Black king counter increments")

	var man_game = GameState.new()
	man_game.no_progress_moves[Rules.RED] = 5
	man_game.no_progress_moves[Rules.BLACK] = 6
	var man_moves = man_game.get_legal_moves()

	check(man_game.play_move(man_moves[0]), "Opening man move succeeds")
	check(
		man_game.no_progress_moves[Rules.RED] == 0
		and man_game.no_progress_moves[Rules.BLACK] == 0,
		"Man move resets both counters"
	)

	var capture_game = GameState.new()
	capture_game.board = empty_board()
	capture_game.board[2][1] = Rules.RED_MAN
	capture_game.board[1][2] = Rules.BLACK_MAN
	capture_game.no_progress_moves[Rules.RED] = 5
	capture_game.no_progress_moves[Rules.BLACK] = 6

	var capture_moves = capture_game.get_legal_moves()
	check(capture_moves.size() == 1, "Capture reset test has one legal move")
	if capture_moves.size() == 1:
		check(capture_game.play_move(capture_moves[0]), "Capture reset move succeeds")
		check(
			capture_game.no_progress_moves[Rules.RED] == 0
			and capture_game.no_progress_moves[Rules.BLACK] == 0,
			"Capture resets both counters"
		)

func test_undo_restores_no_progress_counters() -> void:
	var game = GameState.new()
	game.board = empty_board()
	game.board[0][1] = Rules.RED_KING
	game.board[7][6] = Rules.BLACK_KING
	game.no_progress_moves[Rules.RED] = 3
	game.no_progress_moves[Rules.BLACK] = 4

	var moves = game.get_legal_moves()
	check(not moves.is_empty(), "Undo counter test has a legal move")
	if moves.is_empty():
		return

	check(game.play_move(moves[0]), "King move succeeds before counter undo")
	check(game.no_progress_moves[Rules.RED] == 4, "Red counter increments before undo")
	check(game.undo(), "Undo succeeds after king move")
	check(game.no_progress_moves[Rules.RED] == 3, "Undo restores red counter")
	check(game.no_progress_moves[Rules.BLACK] == 4, "Undo restores black counter")
	check(game.side_to_move == Rules.RED, "Undo restores red turn")
