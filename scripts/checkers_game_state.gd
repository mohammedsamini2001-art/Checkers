class_name CheckersGameState
extends RefCounted

const Rules = preload("res://scripts/checkers_rules.gd")

const STATUS_PLAYING := "playing"
const STATUS_RED_WON := "red_won"
const STATUS_BLACK_WON := "black_won"
const STATUS_DRAW_REPETITION := "draw_repetition"
const STATUS_DRAW_NO_PROGRESS := "draw_no_progress"

const NO_PROGRESS_LIMIT := 40

var board: Array = []
var side_to_move: int = Rules.RED
var status: String = STATUS_PLAYING

var move_history: Array[Dictionary] = []
var undo_stack: Array[Dictionary] = []

var position_counts: Dictionary = {}
var no_progress_moves: Dictionary = {}


func _init() -> void:
    restart()


func restart() -> void:
    board = Rules.create_initial_board()
    side_to_move = Rules.RED
    status = STATUS_PLAYING
    move_history.clear()
    undo_stack.clear()
    position_counts.clear()
    no_progress_moves = {
        Rules.RED: 0,
        Rules.BLACK: 0
    }
    _record_position()


func get_legal_moves() -> Array:
    if status != STATUS_PLAYING:
        return []
    return Rules.get_legal_moves(board, side_to_move)


func play_move(move: Dictionary) -> bool:
    if status != STATUS_PLAYING:
        return false

    var verified_move: Dictionary = {}
    for candidate in get_legal_moves():
        if (
            candidate.get("from") == move.get("from")
            and candidate.get("path") == move.get("path")
        ):
            verified_move = candidate
            break

    if verified_move.is_empty():
        return false

    undo_stack.append(_create_snapshot())

    var moving_side := side_to_move
    var start: Vector2i = verified_move["from"]
    var path: Array = verified_move["path"]
    var destination: Vector2i = path[path.size() - 1]
    var moving_piece: int = board[start.y][start.x]

    var was_man := Rules.is_man(moving_piece)
    var was_capture := not verified_move["captures"].is_empty()

    var next_board := Rules.apply_move(board, verified_move, moving_side)
    if next_board.is_empty():
        undo_stack.pop_back()
        return false

    board = next_board

    move_history.append({
        "side": moving_side,
        "move": verified_move.duplicate(true),
        "was_capture": was_capture,
        "was_man": was_man
    })

    if was_capture or was_man:
        no_progress_moves[Rules.RED] = 0
        no_progress_moves[Rules.BLACK] = 0
    else:
        no_progress_moves[moving_side] += 1

    side_to_move = -moving_side
    _update_game_status()
    return true


func can_claim_repetition(move: Dictionary) -> bool:
    if status != STATUS_PLAYING:
        return false

    var verified_move: Dictionary = {}
    for candidate in get_legal_moves():
        if (
            candidate.get("from") == move.get("from")
            and candidate.get("path") == move.get("path")
        ):
            verified_move = candidate
            break

    if verified_move.is_empty():
        return false

    var next_board := Rules.apply_move(board, verified_move, side_to_move)
    if next_board.is_empty():
        return false

    var next_side := -side_to_move
    var key := _make_position_key(next_board, next_side)
    return int(position_counts.get(key, 0)) >= 2


func claim_repetition_draw(move: Dictionary) -> bool:
    if not can_claim_repetition(move):
        return false
    status = STATUS_DRAW_REPETITION
    return true


func can_claim_no_progress_draw() -> bool:
    if status != STATUS_PLAYING:
        return false

    return (
        no_progress_moves[Rules.RED] >= NO_PROGRESS_LIMIT
        and no_progress_moves[Rules.BLACK] >= NO_PROGRESS_LIMIT
    )


func claim_no_progress_draw() -> bool:
    if not can_claim_no_progress_draw():
        return false
    status = STATUS_DRAW_NO_PROGRESS
    return true


func undo() -> bool:
    if undo_stack.is_empty():
        return false

    var snapshot: Dictionary = undo_stack.pop_back()
    board = _copy_board(snapshot["board"])
    side_to_move = snapshot["side_to_move"]
    status = snapshot["status"]
    position_counts = snapshot["position_counts"].duplicate(true)
    no_progress_moves = snapshot["no_progress_moves"].duplicate(true)

    if not move_history.is_empty():
        move_history.pop_back()

    return true


func restart_game() -> void:
    restart()


func _create_snapshot() -> Dictionary:
    return {
        "board": _copy_board(board),
        "side_to_move": side_to_move,
        "status": status,
        "position_counts": position_counts.duplicate(true),
        "no_progress_moves": no_progress_moves.duplicate(true)
    }


func _copy_board(source: Array) -> Array:
    var result: Array = []
    for row in source:
        result.append(row.duplicate())
    return result


func _make_position_key(source_board: Array, side: int) -> String:
    var key := ""
    for row in range(Rules.BOARD_SIZE):
        for col in range(Rules.BOARD_SIZE):
            key += str(source_board[row][col]) + ","
    return key + "|" + str(side)


func _position_key() -> String:
    return _make_position_key(board, side_to_move)


func _record_position() -> void:
    var key := _position_key()
    position_counts[key] = int(position_counts.get(key, 0)) + 1


func _update_game_status() -> void:
    var winner := Rules.get_winner(board, side_to_move)

    if winner == Rules.RED:
        status = STATUS_RED_WON
        return

    if winner == Rules.BLACK:
        status = STATUS_BLACK_WON
        return

    status = STATUS_PLAYING
    _record_position()
