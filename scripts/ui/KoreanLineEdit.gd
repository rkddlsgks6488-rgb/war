class_name KoreanLineEdit
extends LineEdit
## Windows 내장 게임 뷰 및 웹 환경에서 Godot LineEdit 한글 IME 조합 확정(commit)이
## 누락되어 한 글자만 덮어쓰기 되는 현상을 자동 보정하는 입력기

const CHOSEONG_JAMO := [
	"ㄱ", "ㄲ", "ㄴ", "ㄷ", "ㄸ", "ㄹ", "ㅁ", "ㅂ", "ㅃ", "ㅅ",
	"ㅆ", "ㅇ", "ㅈ", "ㅉ", "ㅊ", "ㅋ", "ㅌ", "ㅍ", "ㅎ"
]
const JONGSEONG_TO_CHO := {
	1: 0,   # ㄱ
	2: 1,   # ㄲ
	4: 2,   # ㄴ
	7: 3,   # ㄷ
	8: 5,   # ㄹ
	16: 6,  # ㅁ
	17: 7,  # ㅂ
	19: 9,  # ㅅ
	20: 10, # ㅆ
	21: 11, # ㅇ
	22: 12, # ㅈ
	23: 14, # ㅊ
	24: 15, # ㅋ
	25: 16, # ㅌ
	26: 17, # ㅍ
	27: 18, # ㅎ
}
# 겹받침 분리 테이블: jong -> [남는 받침, 다음 초성 인덱스]
const COMPOUND_JONG_SPLIT := {
	3: [1, 9],    # ㄳ -> ㄱ + ㅅ
	5: [4, 12],   # ㄵ -> ㄴ + ㅈ
	6: [4, 18],   # ㄶ -> ㄴ + ㅎ
	9: [8, 0],    # ㄺ -> ㄹ + ㄱ
	10: [8, 6],   # ㄻ -> ㄹ + ㅁ
	11: [8, 7],   # ㄼ -> ㄹ + ㅂ
	12: [8, 9],   # ㄽ -> ㄹ + ㅅ
	13: [8, 16],  # ㄾ -> ㄹ + ㅌ
	14: [8, 17],  # ㄿ -> ㄹ + ㅍ
	15: [8, 18],  # ㅀ -> ㄹ + ㅎ
	18: [17, 9],  # ㅄ -> ㅂ + ㅅ
}

var _prev_ime: String = ""
var _prev_text: String = ""
var _last_cancel_msec: int = 0


func _ready() -> void:
	focus_entered.connect(_on_focus_entered)
	text_changed.connect(func(new_t: String):
		_prev_text = new_t
	)


func _on_focus_entered() -> void:
	_prev_ime = ""
	_prev_text = text
	_last_cancel_msec = 0
	var wid := get_window().get_window_id()
	DisplayServer.window_set_ime_active(true, wid)
	DisplayServer.window_set_ime_position(get_global_rect().position + Vector2(10, 32), wid)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var ke := event as InputEventKey
		if ke.pressed:
			if ke.keycode == KEY_BACKSPACE or ke.keycode == KEY_ESCAPE or ke.keycode == KEY_DELETE:
				_last_cancel_msec = Time.get_ticks_msec()
			else:
				_last_cancel_msec = 0


func _notification(what: int) -> void:
	if what == NOTIFICATION_OS_IME_UPDATE and has_focus():
		var curr_ime := DisplayServer.ime_get_text()
		var recently_canceled := (Time.get_ticks_msec() - _last_cancel_msec) <= 150
		if _prev_ime == "" and curr_ime != "":
			# 새 글자 조합이 시작되면 이전 백스페이스 기록 초기화
			_last_cancel_msec = 0
		elif _prev_ime != "" and curr_ime == "" and not recently_canceled and text == _prev_text:
			call_deferred("_check_dropped_ime_commit", _prev_ime, _prev_text)
		elif _prev_ime != "" and curr_ime != "" and curr_ime != _prev_ime and text == _prev_text:
			var commit_str := _detect_dropped_commit(_prev_ime, curr_ime)
			if commit_str != "":
				_insert_at_caret(commit_str)
		_prev_ime = curr_ime
		_prev_text = text


func _check_dropped_ime_commit(prev_ime_val: String, prev_text_val: String) -> void:
	if text == prev_text_val and prev_ime_val != "":
		_insert_at_caret(prev_ime_val)


func _insert_at_caret(s: String) -> void:
	var col := caret_column
	text = text.substr(0, col) + s + text.substr(col)
	caret_column = col + s.length()
	_prev_text = text


func _detect_dropped_commit(prev_s: String, curr_s: String) -> String:
	if prev_s.length() != 1 or curr_s.length() != 1:
		return ""
	var p_code := prev_s.unicode_at(0)
	var c_code := curr_s.unicode_at(0)

	var p_is_syl := p_code >= 0xAC00 and p_code <= 0xD7A3
	var c_is_syl := c_code >= 0xAC00 and c_code <= 0xD7A3
	var p_is_jamo := p_code >= 0x3131 and p_code <= 0x3163
	var c_is_jamo := c_code >= 0x3131 and c_code <= 0x3163

	# 1. 이전이 자모(ㅎ) -> 현재가 완성형(하): 같은 초성이면 조합 중, 아니면 이전 자모 확정
	if p_is_jamo and c_is_syl:
		var c_cho := int((c_code - 0xAC00) / 588)
		if c_cho >= 0 and c_cho < CHOSEONG_JAMO.size() and CHOSEONG_JAMO[c_cho] == prev_s:
			return ""
		return prev_s

	# 2. 이전이 자모 -> 현재도 자모: 모음/쌍자음 변환이 아니면 이전 자모 확정
	if p_is_jamo and c_is_jamo:
		return prev_s

	# 3. 이전이 완성형(한) -> 현재가 자모(ㅁ 또는 백스페이스 ㅎ)
	if p_is_syl and c_is_jamo:
		var p_cho := int((p_code - 0xAC00) / 588)
		# 백스페이스로 초성만 남은 경우(하 -> ㅎ)는 확정하지 않음
		if p_cho >= 0 and p_cho < CHOSEONG_JAMO.size() and CHOSEONG_JAMO[p_cho] == curr_s:
			return ""
		return prev_s

	# 4. 이전이 완성형(한) -> 현재도 완성형(나)
	if p_is_syl and c_is_syl:
		var p_idx := p_code - 0xAC00
		var p_cho := int(p_idx / 588)
		var p_jong := p_idx % 28
		var c_cho := int((c_code - 0xAC00) / 588)

		# 같은 초성이면 같은 글자 조합(하 -> 한 -> 해)
		if p_cho == c_cho:
			return ""

		# 받침이 다음 글자 초성으로 연음 분리된 경우 (한 + ㅏ -> 하 + 나)
		if JONGSEONG_TO_CHO.has(p_jong) and int(JONGSEONG_TO_CHO[p_jong]) == c_cho:
			return String.chr(p_code - p_jong)
		if COMPOUND_JONG_SPLIT.has(p_jong):
			var split_info: Array = COMPOUND_JONG_SPLIT[p_jong]
			if int(split_info[1]) == c_cho:
				return String.chr(p_code - p_jong + int(split_info[0]))

		return prev_s

	return ""
