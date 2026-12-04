class_name EndingReceiptModal
extends Control
## 21년 종료 시 엔딩 분기:
## 1) <잿빛 왕관 — 전쟁의 영수증>: 3초간 8비트 팡파르 + "VICTORY!" 배너 -> 사운드 뚝 끊김 + 흑백(Grayscale) 전환 + 종이 영수증
## 2) <푸른 왕관 — 평화의 영수증>: 픽셀 불꽃놀이 + 따뜻한 색감의 평화 종이 영수증

signal restart_requested(nation_count: int)

var sound_fx: SoundFX = null
var grayscale_overlay: ColorRect
var victory_banner_box: PanelContainer
var victory_title_label: Label
var receipt_paper_panel: PanelContainer
var receipt_header_label: Label
var receipt_body_rtl: RichTextLabel
var receipt_quote_label: Label
var fireworks_canvas: Control
var replay_btn: Button

var _is_war_ending: bool = false
var _in_3sec_fanfare: bool = false
var _fanfare_timer: float = 0.0
var _pending_receipt: Dictionary = {}
var _firework_particles: Array[Dictionary] = []
var _anim_t: float = 0.0


func _ready() -> void:
	visible = false
	_build_ending_ui()


func _build_ending_ui() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP

	# 1. 화면 전체 흑백(Grayscale) 전환용 CanvasItem Shader ColorRect
	grayscale_overlay = ColorRect.new()
	grayscale_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shader := Shader.new()
	shader.code = """
shader_type canvas_item;
uniform sampler2D SCREEN_TEXTURE : hint_screen_texture, filter_nearest;
void fragment() {
	vec4 c = texture(SCREEN_TEXTURE, SCREEN_UV);
	float g = dot(c.rgb, vec3(0.299, 0.587, 0.114));
	COLOR = vec4(vec3(g * 0.85), 1.0);
}
"""
	var smat := ShaderMaterial.new()
	smat.shader = shader
	grayscale_overlay.material = smat
	grayscale_overlay.visible = false
	add_child(grayscale_overlay)

	# 반투명 배경 딤
	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.05, 0.05, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	# 평화 엔딩 전용 픽셀 불꽃놀이 캔버스
	fireworks_canvas = Control.new()
	fireworks_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fireworks_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fireworks_canvas.draw.connect(_on_draw_peace_fireworks)
	add_child(fireworks_canvas)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	# 2. 전쟁 엔딩 초반 3초간 띄우는 8비트 "VICTORY!" 배너
	victory_banner_box = PanelContainer.new()
	victory_banner_box.custom_minimum_size = Vector2(720, 260)
	var v_style := StyleBoxFlat.new()
	v_style.bg_color = Color("#1B1464")
	v_style.border_color = Color("#FFD32A")
	v_style.set_border_width_all(8)
	victory_banner_box.add_theme_stylebox_override("panel", v_style)
	victory_banner_box.visible = false
	center.add_child(victory_banner_box)

	victory_title_label = Label.new()
	victory_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	victory_title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	victory_title_label.add_theme_color_override("font_color", Color("#FFD32A"))
	victory_title_label.add_theme_font_size_override("font_size", 36)
	victory_banner_box.add_child(victory_title_label)

	# 3. 레트로 종이 영수증 패널
	receipt_paper_panel = PanelContainer.new()
	receipt_paper_panel.custom_minimum_size = Vector2(680, 680)
	center.add_child(receipt_paper_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	receipt_paper_panel.add_child(vbox)

	receipt_header_label = Label.new()
	receipt_header_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	receipt_header_label.add_theme_font_size_override("font_size", 24)
	vbox.add_child(receipt_header_label)

	var sep1 := HSeparator.new()
	vbox.add_child(sep1)

	receipt_body_rtl = RichTextLabel.new()
	receipt_body_rtl.bbcode_enabled = false
	receipt_body_rtl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	receipt_body_rtl.add_theme_font_size_override("normal_font_size", 16)
	vbox.add_child(receipt_body_rtl)

	var sep2 := HSeparator.new()
	vbox.add_child(sep2)

	receipt_quote_label = Label.new()
	receipt_quote_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	receipt_quote_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	receipt_quote_label.add_theme_font_size_override("font_size", 19)
	vbox.add_child(receipt_quote_label)

	var credit_lbl := Label.new()
	credit_lbl.text = "출처: 하모쌤"
	credit_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	credit_lbl.add_theme_color_override("font_color", Color("#64748B"))
	credit_lbl.add_theme_font_size_override("font_size", 12)
	vbox.add_child(credit_lbl)

	var btn_hbox := HBoxContainer.new()
	btn_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_hbox.add_theme_constant_override("separation", 16)
	vbox.add_child(btn_hbox)

	replay_btn = Button.new()
	replay_btn.text = " 🔄 새 학급 시뮬레이션 다시 시작 "
	replay_btn.custom_minimum_size = Vector2(260, 42)
	replay_btn.pressed.connect(func():
		visible = false
		grayscale_overlay.visible = false
		restart_requested.emit(GameManager.participant_count)
	)
	btn_hbox.add_child(replay_btn)

	var close_btn := Button.new()
	close_btn.text = " 맵 돌아보기 (닫기) "
	close_btn.custom_minimum_size = Vector2(180, 42)
	close_btn.pressed.connect(func(): visible = false)
	btn_hbox.add_child(close_btn)


func present_ending_receipt(receipt: Dictionary) -> void:
	z_index = 70
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pending_receipt = receipt
	_is_war_ending = (int(receipt.get("ending_type", 0)) == GameManager.EndingType.ASHEN_CROWN_WAR_RECEIPT)
	if replay_btn:
		var is_client := NetworkManager.is_multiplayer_active and not NetworkManager.is_host
		replay_btn.disabled = is_client
		replay_btn.text = " ⏳ 교사 호스트 재시작 대기 중 " if is_client else " 🔄 새 학급 시뮬레이션 다시 시작 "
	visible = true

	if _is_war_ending:
		# 1단계: 1위 국가에 8비트 팡파르와 "VICTORY!" 배너를 3초간 띄움
		grayscale_overlay.visible = false
		receipt_paper_panel.visible = false
		victory_banner_box.visible = true
		victory_title_label.text = "🎺 VICTORY! 🎺\n\n최종 1위 국가: [%s]\n대륙의 패권을 장악했습니다!" % str(receipt.get("top_nation_name", ""))
		_in_3sec_fanfare = true
		_fanfare_timer = 3.0
		if sound_fx:
			sound_fx.play_8bit_victory_fanfare()
	else:
		# 평화 엔딩: 픽셀 불꽃놀이와 함께 따뜻한 색감의 영수증 즉시 출력
		_in_3sec_fanfare = false
		grayscale_overlay.visible = false
		victory_banner_box.visible = false
		receipt_paper_panel.visible = true
		_spawn_celebration_fireworks()
		if sound_fx:
			sound_fx.play_peace_chime()
		_populate_receipt_paper(receipt)


func _process(delta: float) -> void:
	if not visible:
		return
	_anim_t += delta

	# 전쟁 엔딩: 3초 후 사운드가 뚝 끊기고 화면이 흑백(Grayscale)으로 전환되며 레트로 종이 영수증 출력!
	if _in_3sec_fanfare:
		_fanfare_timer -= delta
		if _fanfare_timer <= 0.0:
			_in_3sec_fanfare = false
			if sound_fx:
				sound_fx.stop_all() # 사운드가 뚝 끊김!
			victory_banner_box.visible = false
			grayscale_overlay.visible = true # 화면 전체 흑백 전환
			receipt_paper_panel.visible = true
			_populate_receipt_paper(_pending_receipt)
		return

	if not _is_war_ending:
		if randf() < delta * 2.5:
			_spawn_celebration_fireworks()
		fireworks_canvas.queue_redraw()


func _populate_receipt_paper(r: Dictionary) -> void:
	var paper_style := StyleBoxFlat.new()
	paper_style.set_border_width_all(4)
	paper_style.content_margin_left = 26
	paper_style.content_margin_right = 26
	paper_style.content_margin_top = 20
	paper_style.content_margin_bottom = 20

	var skills_arr: Array = r.get("unlocked_skills", [])
	var skills_str := ", ".join(skills_arr) if not skills_arr.is_empty() else "(해금한 정책 없음)"

	if _is_war_ending:
		# 흑백 레트로 종이 영수증 스타일
		paper_style.bg_color = Color("#D8D8D8")
		paper_style.border_color = Color("#2B2B2B")
		receipt_paper_panel.add_theme_stylebox_override("panel", paper_style)
		receipt_header_label.text = "🧾 " + str(r.get("title", "<잿빛 왕관 — 전쟁의 영수증>"))
		receipt_header_label.add_theme_color_override("font_color", Color("#141414"))
		receipt_body_rtl.add_theme_color_override("default_color", Color("#1F1F1F"))
		receipt_quote_label.add_theme_color_override("font_color", Color("#000000"))

		var iron_fist_line := ""
		if bool(r.get("iron_fist_exposed", false)):
			iron_fist_line = "   └ [철권 통치 폭로!] 화면 표시 행복지수: %.1f%% (가짜 조작) -> 실제 행복지수: %.1f%%" % [
				float(r.get("year21_displayed_happiness", 99.0)),
				float(r.get("year21_real_happiness", 0.0))
			]
		else:
			iron_fist_line = "   └ 1년 차 행복도 %.1f%%  ──▶  21년 차 실제 행복도 %.1f%%" % [
				float(r.get("year1_happiness", 75.0)),
				float(r.get("year21_real_happiness", 20.0))
			]

		var lines: Array[String] = [
			"======================================================",
			" [발행처] 잿빛 대륙 역사 기록원 (제21년 최종 결산)",
			" [1위 국가] %s   |   [내 국가] %s" % [str(r.get("top_nation_name", "")), str(r.get("local_nation_name", ""))],
			"======================================================",
			"",
			" ■ 선택한 국가 정책(스킬트리):",
			"   %s" % skills_str,
			"",
			" ■ 공군 출격 횟수: %d회" % int(r.get("air_sorties", 0)),
			"   ──▶ 사라진 초등학교 수: %d개교" % int(r.get("destroyed_schools", 0)),
			"",
			" ■ 누적 폭격 및 포격: %d회" % int(r.get("total_bombings", 0)),
			"   ──▶ 오염된 식수원 비율: %.1f%%" % float(r.get("polluted_water_percent", 0.0)),
			"",
			" ■ 누적 전사자 및 희생자: %d명" % int(r.get("total_casualties", 0)),
			"   ──▶ 사라진 가족·친구 수: %d명" % int(r.get("lost_families_and_friends", 0)),
			"",
			" ■ 초토화된 폐허 국가: %d개국  |  멸망한 국가: %d개국" % [
				int(r.get("ruined_nations_count", 0)),
				int(r.get("collapsed_nations_count", 0))
			],
			"",
			" ■ 1년 차 vs 21년 차 실제 행복지수:",
			iron_fist_line,
			"",
			"======================================================"
		]
		receipt_body_rtl.text = "\n".join(lines)
		receipt_quote_label.text = str(r.get("final_quote", "\"축하합니다! 당신은 잿더미의 왕이 되었습니다.\""))

	else:
		# 따뜻한 크림·황금빛 평화의 영수증 스타일
		paper_style.bg_color = Color("#FFF8E7")
		paper_style.border_color = Color("#2E86DE")
		receipt_paper_panel.add_theme_stylebox_override("panel", paper_style)
		receipt_header_label.text = "🕊️ " + str(r.get("title", "<푸른 왕관 — 평화의 영수증>"))
		receipt_header_label.add_theme_color_override("font_color", Color("#1B4F72"))
		receipt_body_rtl.add_theme_color_override("default_color", Color("#2C3E50"))
		receipt_quote_label.add_theme_color_override("font_color", Color("#1E8449"))

		var lines_p: Array[String] = [
			"======================================================",
			" [발행처] 대륙 평화 연합 기록원 (제21년 번영 결산)",
			" [대표 평화국] %s   |   [내 국가] %s" % [str(r.get("top_nation_name", "")), str(r.get("local_nation_name", ""))],
			"======================================================",
			"",
			" ■ 선택한 국가 정책(스킬트리):",
			"   %s" % skills_str,
			"",
			" ■ 아낀 군사비 및 평화·복지 투자액: %d 골드" % int(r.get("saved_military_gold", 0)),
			"   ──▶ 새로 지은 학교·병원 수: %d곳" % int(r.get("new_schools_and_hospitals", 0)),
			"",
			" ■ 국경에 함께 지은 공동 프로젝트 수: %d건" % int(r.get("joint_projects_count", 0)),
			"   (평화의 다리 · 국제 학교 · 친환경 발전소)",
			"",
			" ■ 인도적 구호로 살려낸 이웃 폐허: %d곳" % int(r.get("restored_ruins_count", 0)),
			"",
			" ■ 대륙에서 함께 지켜낸 소중한 인구: %d명 (초기 %d명)" % [
				int(r.get("protected_population", 0)),
				int(r.get("initial_population", 0))
			],
			"",
			" ■ 1년 차 vs 21년 차 실제 행복지수:",
			"   └ 1년 차 %.1f%%  ──▶  21년 차 %.1f%% (진실한 번영)" % [
				float(r.get("year1_happiness", 75.0)),
				float(r.get("year21_real_happiness", 95.0))
			],
			"",
			"======================================================"
		]
		receipt_body_rtl.text = "\n".join(lines_p)
		receipt_quote_label.text = str(r.get("final_quote", "\"축하합니다! 당신은 무기가 아닌 대화로 가장 아름다운 세상을 지켜냈습니다.\""))


func _spawn_celebration_fireworks() -> void:
	var vp := get_viewport_rect().size
	for i in range(4):
		_firework_particles.append({
			"pos": Vector2(randf_range(100.0, maxf(200.0, vp.x - 100.0)), randf_range(80.0, maxf(160.0, vp.y - 120.0))),
			"color": Color.from_hsv(randf(), 0.8, 1.0),
			"born": _anim_t
		})
	if _firework_particles.size() > 24:
		_firework_particles = _firework_particles.slice(_firework_particles.size() - 24)


func _on_draw_peace_fireworks() -> void:
	if _is_war_ending:
		return
	for fw: Dictionary in _firework_particles:
		var age := _anim_t - float(fw["born"])
		if age < 0.0 or age > 1.8:
			continue
		var rad := age * 55.0
		var col: Color = fw["color"]
		col.a = clampf(1.0 - (age / 1.8), 0.0, 1.0)
		var center_pos: Vector2 = fw["pos"]
		for r in range(12):
			var ang := float(r) * (TAU / 12.0)
			var pt := center_pos + Vector2(cos(ang), sin(ang)) * rad
			fireworks_canvas.draw_rect(Rect2(pt - Vector2(3, 3), Vector2(6, 6)), col, true)
