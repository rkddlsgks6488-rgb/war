class_name AdvisorNarrationBar
extends PanelContainer
## 하단 나무 판자 내레이션 바 (좌측 조언자 픽셀 초상화 + 우측 타자기 효과 텍스트)

var portrait_box: Control
var speaker_label: Label
var message_label: RichTextLabel
var sound_fx: SoundFX = null
var _portrait_atlas: Texture2D = preload("res://assets/custom_pixel_art.png")

var _current_archetype: int = ThemeProfile.Archetype.AGRI_WELFARE
var _full_text: String = ""
var _char_index: int = 0
var _type_accum: float = 0.0
var _is_typing: bool = false


func _ready() -> void:
	_setup_wood_plank_style()
	_build_layout()


func _setup_wood_plank_style() -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#3D2718") # 짙은 나무 판자 배경
	style.border_color = Color("#A8774C") # 크림/갈색 레트로 테두리
	style.set_border_width_all(4)
	style.set_corner_radius_all(4)
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	add_theme_stylebox_override("panel", style)


func _build_layout() -> void:
	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 16)
	add_child(hbox)

	# 좌측 조언자 픽셀 초상화 프레임
	var portrait_frame := PanelContainer.new()
	var p_style := StyleBoxFlat.new()
	p_style.bg_color = Color("#F5E9D0")
	p_style.border_color = Color("#7A5230")
	p_style.set_border_width_all(3)
	portrait_frame.add_theme_stylebox_override("panel", p_style)
	portrait_frame.custom_minimum_size = Vector2(72, 72)
	hbox.add_child(portrait_frame)

	portrait_box = Control.new()
	portrait_box.custom_minimum_size = Vector2(64, 64)
	portrait_box.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	portrait_box.draw.connect(_on_draw_pixel_portrait)
	portrait_frame.add_child(portrait_box)

	# 우측 화자 이름 + 타자기 텍스트 영역
	var vbox := VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override("separation", 4)
	hbox.add_child(vbox)

	speaker_label = Label.new()
	speaker_label.text = "[왕실 조언자]"
	speaker_label.add_theme_color_override("font_color", Color("#FFE082"))
	speaker_label.add_theme_font_size_override("font_size", 15)
	vbox.add_child(speaker_label)

	message_label = RichTextLabel.new()
	message_label.bbcode_enabled = false
	message_label.fit_content = true
	message_label.scroll_active = false
	message_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	message_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	message_label.add_theme_color_override("default_color", Color("#F5E9D0"))
	message_label.add_theme_font_size_override("normal_font_size", 15)
	vbox.add_child(message_label)


func show_narration(speaker: String, text: String, archetype: int = 0) -> void:
	_current_archetype = archetype
	speaker_label.text = "▶ %s" % speaker
	_full_text = text
	_char_index = 0
	message_label.text = ""
	_is_typing = true
	if portrait_box:
		portrait_box.queue_redraw()


func _process(delta: float) -> void:
	if not _is_typing:
		return
	_type_accum += delta
	if _type_accum >= 0.024:
		_type_accum = 0.0
		_char_index += 1
		message_label.text = _full_text.substr(0, _char_index)
		if sound_fx and (_char_index % 3 == 0):
			sound_fx.play_typewriter_blip(580.0 + float(_current_archetype * 60))
		if _char_index >= _full_text.length():
			_is_typing = false


func _on_draw_pixel_portrait() -> void:
	var idx := clampi(_current_archetype, 0, 3)
	var src_rect := Rect2(float(idx * 24), 48.0, 24.0, 24.0)
	portrait_box.draw_texture_rect_region(_portrait_atlas, Rect2(0, 0, 64, 64), src_rect)
