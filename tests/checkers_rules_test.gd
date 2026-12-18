extends SceneTree

const Rules = preload("res://scripts/checkers_rules.gd")

var passed := 0
var failed := 0


func _initialize() -> void:
        test_initial_board()
        test_initial_legal_moves()
        test_mandatory_capture()
        test_multi_jump()
        test_promotion()
        test_illegal_move()
        test_king_moves_backward()
        test_man_cannot_capture_backward()
        test_promotion_ends_capture()
        test_tampered_capture_data()
        test_original_board_unchanged()

        print("")
        print("=== CHECKERS RULES TEST RESULTS ===")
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
        var board: Array = []
        for row in range(8):
                var cells: Array = []
                for col in range(8):
                        cells.append(Rules.EMPTY)
                board.append(cells)
        return board


func test_initial_board() -> void:
        var board = Rules.create_initial_board()
        check(Rules.count_pieces(board, Rules.RED) == 12, "Initial red pieces")
        check(Rules.count_pieces(board, Rules.BLACK) == 12, "Initial black pieces")


func test_initial_legal_moves() -> void:
        var board = Rules.create_initial_board()
        var moves = Rules.get_legal_moves(board, Rules.RED)
        check(moves.size() == 7, "Seven opening moves for red")


func test_mandatory_capture() -> void:
        var board = empty_board()
        board[5][0] = Rules.RED_MAN
        board[4][1] = Rules.BLACK_MAN

        var moves = Rules.get_legal_moves(board, Rules.RED)
        check(moves.size() == 1, "Capture is mandatory")
        check(moves[0]["captures"].size() == 1, "Mandatory capture identifies victim")


func test_multi_jump() -> void:
        var board = empty_board()
        board[5][0] = Rules.RED_MAN
        board[4][1] = Rules.BLACK_MAN
        board[2][3] = Rules.BLACK_MAN

        var moves = Rules.get_legal_moves(board, Rules.RED)
        check(moves.size() == 1, "Multi-jump is one complete move")

        if moves.size() == 1:
                check(moves[0]["path"].size() == 2, "Multi-jump has two landings")
                check(moves[0]["captures"].size() == 2, "Multi-jump captures both pieces")


func test_promotion() -> void:
        var board = empty_board()
        board[2][1] = Rules.RED_MAN
        board[1][2] = Rules.BLACK_MAN

        var moves = Rules.get_legal_moves(board, Rules.RED)
        check(moves.size() == 1, "Promotion capture is generated")

        if moves.size() == 1:
                var result = Rules.apply_move(board, moves[0], Rules.RED)
                check(result[0][3] == Rules.RED_KING, "Red promotes to king")
                check(result[1][2] == Rules.EMPTY, "Captured piece is removed")


func test_illegal_move() -> void:
        var board = Rules.create_initial_board()
        var illegal = {
                "from": Vector2i(0, 5),
                "path": [Vector2i(0, 4)],
                "captures": []
        }
        var result = Rules.apply_move(board, illegal, Rules.RED)
        check(result.is_empty(), "Illegal move is rejected")


func test_king_moves_backward() -> void:
        var board = empty_board()
        board[3][3] = Rules.RED_KING

        var moves = Rules.get_legal_moves(board, Rules.RED)
        check(moves.size() == 4, "King moves in all four diagonal directions")


func test_man_cannot_capture_backward() -> void:
        var board = empty_board()
        board[3][3] = Rules.RED_MAN
        board[4][2] = Rules.BLACK_MAN

        var moves = Rules.get_legal_moves(board, Rules.RED)
        var has_capture := false

        for move in moves:
                if not move["captures"].is_empty():
                        has_capture = true

        check(not has_capture, "Man cannot capture backward")


func test_promotion_ends_capture() -> void:
        var board = empty_board()
        board[2][1] = Rules.RED_MAN
        board[1][2] = Rules.BLACK_MAN
        board[1][4] = Rules.BLACK_MAN

        var moves = Rules.get_legal_moves(board, Rules.RED)
        check(moves.size() == 1, "Promotion position has one legal move")

        if moves.size() == 1:
                check(
                        moves[0]["path"].size() == 1,
                        "Capture ends immediately on promotion"
                )

                var result = Rules.apply_move(board, moves[0], Rules.RED)
                check(
                        result[1][4] == Rules.BLACK_MAN,
                        "Piece beyond promotion remains uncaptured"
                )


func test_tampered_capture_data() -> void:
        var board = empty_board()
        board[5][0] = Rules.RED_MAN
        board[4][1] = Rules.BLACK_MAN

        var moves = Rules.get_legal_moves(board, Rules.RED)
        var move = moves[0].duplicate(true)
        move["captures"] = []

        var result = Rules.apply_move(board, move, Rules.RED)
        check(
                result[4][1] == Rules.EMPTY,
                "Verified capture data is used"
        )


func test_original_board_unchanged() -> void:
        var board = Rules.create_initial_board()
        var moves = Rules.get_legal_moves(board, Rules.RED)
        var original_piece = board[5][0]

        Rules.apply_move(board, moves[0], Rules.RED)

        check(
                board[5][0] == original_piece,
                "Applying a move preserves the original board"
        )
