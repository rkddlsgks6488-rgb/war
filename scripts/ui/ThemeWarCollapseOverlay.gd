class_name ThemeWarCollapseOverlay
extends Control
## 나라별 4가지 테마(Archetype)별 차별화된 [전쟁 돌입 경고 UI] 및 [멸망 패배 UI] 오버레이

var sound_fx: SoundFX = null
var card_panel: PanelContainer
var art_canvas: Control
var badge_label: Label
var title_label: Label
var desc_label: Label
var quote_label: Label
var fake_happiness_glitch_label: Label

var _is_collapse_mode: bool = false
var _current_archetype: int = ThemeProfile.Archetype.AGRI_WELFARE
var _anim_t: float = 0.0
var _auto_hide_timer: float = 0.0
var _base_card_pos: Vector2 = Vector2.ZERO


func _ready() -> void:
	visible = false
	_build_overlay_ui()


func _build_overlay_ui() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP

	var bg_dim := ColorRect.new()
	bg_dim.color = Color(0.08, 0.02, 0.02, 0.72)
	bg_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg_dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	card_panel = PanelContainer.new()
	card_panel.custom_minimum_size = Vector2(760, 440)
	center.add_child(card_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	card_panel.add_child(vbox)

	badge_label = Label.new()
	badge_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge_label.add_theme_font_size_override("font_size", 15)
	vbox.add_child(badge_label)

	title_label = Label.new()
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.add_theme_font_size_override("font_size", 24)
	vbox.add_child(title_label)

	# 테마별 픽셀 아트 연출 캔버스 (풍차, 과부하 톱니바퀴, 블루스크린 NO SIGNAL, 찢기는 포스터)
	art_canvas = Control.new()
	art_canvas.custom_minimum_size = Vector2(680, 170)
	art_canvas.draw.connect(_on_draw_theme_visual)
	vbox.add_child(art_canvas)

	fake_happiness_glitch_label = Label.new()
	fake_happiness_glitch_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	fake_happiness_glitch_label.add_theme_font_size_override("font_size", 22)
	fake_happiness_glitch_label.visible = false
	vbox.add_child(fake_happiness_glitch_label)

	desc_label = Label.new()
	desc_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_label.add_theme_font_size_override("font_size", 15)
	vbox.add_child(desc_label)

	quote_label = Label.new()
	quote_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	quote_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	quote_label.add_theme_font_size_override("font_size", 19)
	vbox.add_child(quote_label)

	var close_btn := Button.new()
	close_btn.text = " [확인 및 닫기] "
	close_btn.custom_minimum_size = Vector2(200, 40)
	close_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close_btn.pressed.connect(func(): visible = false)
	vbox.add_child(close_btn)


## 전쟁 돌입 시 테마별 차별화 경고 UI 표시
func show_war_warning(attacker_name: String, defender: NationData) -> void:
	z_index = 60
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_is_collapse_mode = false
	_current_archetype = defender.archetype
	var profile := defender.theme_profile if defender.theme_profile else ThemeProfile.create_preset(defender.archetype)

	_apply_theme_frame_style(profile, false)
	badge_label.text = "[%s] %s -> %s 침공 경보" % [profile.theme_name, attacker_name, defender.nation_name]
	title_label.text = profile.war_alert_title
	desc_label.text = "%s\n%s" % [profile.war_alert_visual_cue, profile.war_narration]
	quote_label.text = "전투가 벌어진 영토는 '검게 탄 폐허(생산량 0)'로 변하며, 인도적 구호로만 복구할 수 있습니다."
	fake_happiness_glitch_label.visible = false

	_anim_t = 0.0
	_auto_hide_timer = 5.5
	visible = true
	if sound_fx:
		sound_fx.play_war_alarm(_current_archetype)
	art_canvas.queue_redraw()


## 국가 멸망(파산/인구 고갈/점령) 시 테마별 차별화 패배 UI 표시
func show_collapse_screen(nation: NationData, reason: String) -> void:
	z_index = 60
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_is_collapse_mode = true
	_current_archetype = nation.archetype
	var profile := nation.theme_profile if nation.theme_profile else ThemeProfile.create_preset(nation.archetype)

	_apply_theme_frame_style(profile, true)
	badge_label.text = "[%s (%s) 멸망] %s" % [nation.nation_name, profile.theme_name, reason]
	title_label.text = profile.collapse_title
	desc_label.text = profile.collapse_visual_desc
	quote_label.text = profile.collapse_quote

	fake_happiness_glitch_label.visible = (
		_current_archetype == ThemeProfile.Archetype.PROPAGANDA_REGIME
		or nation.fake_happiness_active
	)

	_anim_t = 0.0
	_auto_hide_timer = 9.0
	visible = true
	if sound_fx:
		sound_fx.play_war_alarm(_current_archetype)
	art_canvas.queue_redraw()


func _apply_theme_frame_style(profile: ThemeProfile, is_collapse: bool) -> void:
	var style := StyleBoxFlat.new()
	style.set_border_width_all(6)
	style.content_margin_left = 24
	style.content_margin_right = 24
	style.content_margin_top = 18
	style.content_margin_bottom = 18

	match profile.archetype:
		ThemeProfile.Archetype.AGRI_WELFARE:
			# 1. 농업·복지형: 흔들리는 나무 프레임 / 찢어진 종이 창
			style.bg_color = Color("#3D1E16") if not is_collapse else Color("#2E2620")
			style.border_color = Color("#8C5830")
			title_label.add_theme_color_override("font_color", Color("#FFD180"))
			quote_label.add_theme_color_override("font_color", Color("#FFF3E0"))
		ThemeProfile.Archetype.INDUSTRY_WAR:
			# 2. 산업·전시통제형: 붉은 비상등 철제 패널 / 금 간 철판 UI
			style.bg_color = Color("#262B30")
			style.border_color = Color("#D63031") if not is_collapse else Color("#636E72")
			title_label.add_theme_color_override("font_color", Color("#FF7675"))
			quote_label.add_theme_color_override("font_color", Color("#DFE6E9"))
		ThemeProfile.Archetype.TECH_TRADE:
			# 3. 기술·무역형: 사이버 글리치 / 블루스크린(NO SIGNAL)
			style.bg_color = Color("#0A1931") if not is_collapse else Color("#002080")
			style.border_color = Color("#00D2D3") if not is_collapse else Color("#FFFFFF")
			title_label.add_theme_color_override("font_color", Color("#48DBFB"))
			quote_label.add_theme_color_override("font_color", Color("#FFFFFF"))
		ThemeProfile.Archetype.PROPAGANDA_REGIME:
			# 4. 정치선동·독재형: 붉은 확성기 선전 포스터 / 찢기는 포스터 + 99%->0% 추락 글리치
			style.bg_color = Color("#4A0E0E") if not is_collapse else Color("#1E1414")
			style.border_color = Color("#FF3F34")
			title_label.add_theme_color_override("font_color", Color("#FFD32A"))
			quote_label.add_theme_color_override("font_color", Color("#FF9F9A"))

	card_panel.add_theme_stylebox_override("panel", style)
	badge_label.add_theme_color_override("font_color", Color("#FFEAA7"))
	desc_label.add_theme_color_override("font_color", Color("#E0D6C8"))


func _process(delta: float) -> void:
	if not visible:
		return
	_anim_t += delta
	_auto_hide_timer -= delta
	if _auto_hide_timer <= 0.0:
		visible = false
		return

	# 정치선동·독재형 멸망 시 조작된 행복지수 99%가 깨지며 0%로 추락하는 실시간 글리치
	if fake_happiness_glitch_label.visible:
		var drop_ratio := clampf(_anim_t / 2.5, 0.0, 1.0)
		var display_val := int(round(lerpf(99.0, 0.0, drop_ratio)))
		var glitch_tag := "ERR#99%" if (int(_anim_t * 14.0) % 2 == 0 and drop_ratio < 0.85) else ("%d%%" % display_val)
		fake_happiness_glitch_label.text = "⚡ [통계 조작 폭로] 공식 발표 행복지수 99%% ──▶ 실제 행복지수: %s" % glitch_tag
		fake_happiness_glitch_label.add_theme_color_override(
			"font_color",
			Color("#FF3F34") if (int(_anim_t * 10.0) % 2 == 0) else Color("#FFD32A")
		)

	art_canvas.queue_redraw()


func _on_draw_theme_visual() -> void:
	var w := art_canvas.size.x
	var h := art_canvas.size.y
	var center := Vector2(w * 0.5, h * 0.5)
	var font := ThemeDB.fallback_font

	match _current_archetype:
		ThemeProfile.Archetype.AGRI_WELFARE:
			# [전쟁] 붉은 하늘 + 마을 대피 사이렌 / [멸망] 불탄 밀밭과 날개 멈춘 풍차
			var sky_col := Color("#8F1D1D") if not _is_collapse_mode else Color("#2C221E")
			art_canvas.draw_rect(Rect2(20, 10, w - 40, h - 20), sky_col, true)
			# 밀밭 (전쟁 시 붉은 불길, 멸망 시 검게 탄 잿빛 밀밭)
			var field_col := Color("#A35C2B") if not _is_collapse_mode else Color("#221E1B")
			art_canvas.draw_rect(Rect2(20, h - 55, w - 40, 45), field_col, true)
			# 풍차 기둥
			art_canvas.draw_rect(Rect2(center.x - 16, center.y - 20, 32, 65), Color("#6B4423"), true)
			# 풍차 날개 (전쟁 시 급회전, 멸망 시 부러진 채 정지)
			var blade_angle := (_anim_t * 6.0) if not _is_collapse_mode else 0.45
			for i in range(4):
				var a := blade_angle + float(i) * (PI * 0.5)
				var len := 46.0 if (not _is_collapse_mode or i != 1) else 18.0
				art_canvas.draw_line(center + Vector2(0, -12), center + Vector2(0, -12) + Vector2(cos(a), sin(a)) * len, Color("#F5E9D0"), 5.0)

		ThemeProfile.Archetype.INDUSTRY_WAR:
			# [전쟁] 붉은 비상등 철제 패널 + 과부하 톱니바퀴 / [멸망] 멈춘 굴뚝과 녹슨 탱크, 금 간 철판
			art_canvas.draw_rect(Rect2(20, 10, w - 40, h - 20), Color("#1E242B"), true)
			# 비상등 점멸
			var beacon_on := (not _is_collapse_mode) and (int(_anim_t * 8.0) % 2 == 0)
			art_canvas.draw_circle(Vector2(85, 45), 18.0, Color("#FF2E2E") if beacon_on else Color("#4A1212"))
			# 톱니바퀴 2개 (전쟁 시 과부하 회전, 멸망 시 녹슨 채 정지)
			var gear_rot := (_anim_t * 8.0) if not _is_collapse_mode else 0.0
			var gear_col := Color("#95A5A6") if not _is_collapse_mode else Color("#6E473B")
			_draw_pixel_gear(center + Vector2(-45, 0), 34.0, gear_rot, gear_col)
			_draw_pixel_gear(center + Vector2(45, 10), 28.0, -gear_rot, gear_col)
			if _is_collapse_mode:
				# 금 간 철판 크랙 라인
				art_canvas.draw_line(Vector2(120, 15), Vector2(340, 95), Color("#111111"), 4.0)
				art_canvas.draw_line(Vector2(340, 95), Vector2(520, 150), Color("#111111"), 4.0)

		ThemeProfile.Archetype.TECH_TRADE:
			# [전쟁] 화면 글리치 노이즈 + 끊어지는 무역선 / [멸망] 깨진 모니터 + 블루스크린(NO SIGNAL)
			var bsod_col := Color("#001B44") if not _is_collapse_mode else Color("#0000AA")
			art_canvas.draw_rect(Rect2(20, 10, w - 40, h - 20), bsod_col, true)
			# 글리치 노이즈 바
			for i in range(8):
				var gy := 18.0 + fmod(float(i * 23) + _anim_t * 90.0, h - 36.0)
				var gx := 30.0 + float((i * 73) % int(w - 160.0))
				art_canvas.draw_rect(Rect2(gx, gy, 110, 6), Color(0.0, 1.0, 1.0, 0.55), true)
			var msg := "SYSTEM ALERT // TRADE ROUTE LOST" if not _is_collapse_mode else "*** STOP: 0x000000FE  [ NO SIGNAL ]"
			art_canvas.draw_string(font, center + Vector2(-170, 6), msg, HORIZONTAL_ALIGNMENT_CENTER, -1, 18, Color("#FFFFFF"))

		ThemeProfile.Archetype.PROPAGANDA_REGIME:
			# [전쟁] 붉은 확성기 + 선전 포스터 / [멸망] 찢기는 포스터 + 99%->0% 추락 글리치
			art_canvas.draw_rect(Rect2(20, 10, w - 40, h - 20), Color("#6E1414") if not _is_collapse_mode else Color("#261919"), true)
			# 확성기 픽셀 도형
			art_canvas.draw_colored_polygon(PackedVector2Array([
				center + Vector2(-60, 0),
				center + Vector2(30, -40),
				center + Vector2(30, 40)
			]), Color("#FFD32A") if not _is_collapse_mode else Color("#5C4B3B"))
			if _is_collapse_mode:
				# 찢어진 포스터 균열
				art_canvas.draw_line(Vector2(center.x - 140, 12), Vector2(center.x + 120, h - 12), Color("#0D0A0A"), 10.0)


func _draw_pixel_gear(pos: Vector2, radius: float, rot: float, col: Color) -> void:
	art_canvas.draw_circle(pos, radius, col)
	for i in range(8):
		var a := rot + float(i) * (TAU / 8.0)
		var p := pos + Vector2(cos(a), sin(a)) * (radius + 6.0)
		art_canvas.draw_rect(Rect2(p - Vector2(5, 5), Vector2(10, 10)), col, true)
	art_canvas.draw_circle(pos, radius * 0.4, Color("#1E242B"))
