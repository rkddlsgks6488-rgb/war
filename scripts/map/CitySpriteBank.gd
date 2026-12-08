class_name CitySpriteBank
extends RefCounted
## 업로드된 도시 에셋(assets/sprites/city_buildings.jpg)에서
## 1) 외곽 BFS Flood-Fill로 어두운 회색 배경만 투명화(건물 검은 윤곽선 보존)
## 2) 4개 행(주거 / 공공·상업 / 산업·인프라 / 파괴된 폐허 건물)별 개별 AtlasTexture 자동 슬라이싱

const SHEET_PATH: String = "res://assets/sprites/city_buildings.jpg"

var atlas_texture: ImageTexture = null
var residential_buildings: Array[AtlasTexture] = []  ## Row 0: 주택·타운하우스·아파트
var civic_buildings: Array[AtlasTexture] = []        ## Row 1: 시청·병원·빌딩·상점
var industrial_buildings: Array[AtlasTexture] = []   ## Row 2: 공장·창고·발전소·급수탑
var ruined_buildings: Array[AtlasTexture] = []       ## Row 3: 전쟁으로 파괴된 폐허 건물


func load_and_slice() -> bool:
	var abs_path := ProjectSettings.globalize_path(SHEET_PATH)
	var img: Image = null
	if FileAccess.file_exists(abs_path):
		img = Image.load_from_file(abs_path)
	if img == null or img.is_empty():
		var tex: Texture2D = ResourceLoader.load(SHEET_PATH)
		if tex == null:
			return false
		img = tex.get_image()
	if img == null or img.is_empty():
		return false

	img = img.duplicate()
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)

	_remove_background_flood_fill(img)
	atlas_texture = ImageTexture.create_from_image(img)

	var w := img.get_width()
	var h := img.get_height()
	var row_bands := _find_horizontal_bands(img, w, h)

	if row_bands.size() >= 1:
		residential_buildings = _slice_row_sprites(img, row_bands[0], w)
	if row_bands.size() >= 2:
		civic_buildings = _slice_row_sprites(img, row_bands[1], w)
	if row_bands.size() >= 3:
		industrial_buildings = _slice_row_sprites(img, row_bands[2], w)
	if row_bands.size() >= 4:
		ruined_buildings = _slice_row_sprites(img, row_bands[3], w)

	return not residential_buildings.is_empty() or not civic_buildings.is_empty()


func _remove_background_flood_fill(img: Image) -> void:
	var w := img.get_width()
	var h := img.get_height()
	if w == 0 or h == 0:
		return

	var bg_ref := img.get_pixel(0, 0)
	var visited := PackedByteArray()
	visited.resize(w * h)
	visited.fill(0)

	var queue: Array[Vector2i] = []
	for x in range(w):
		queue.append(Vector2i(x, 0))
		queue.append(Vector2i(x, h - 1))
	for y in range(h):
		queue.append(Vector2i(0, y))
		queue.append(Vector2i(w - 1, y))

	var head := 0
	while head < queue.size():
		var pt := queue[head]
		head += 1
		if pt.x < 0 or pt.x >= w or pt.y < 0 or pt.y >= h:
			continue
		var idx := pt.y * w + pt.x
		if visited[idx] == 1:
			continue
		visited[idx] = 1

		var c := img.get_pixel(pt.x, pt.y)
		var dist := absf(c.r - bg_ref.r) + absf(c.g - bg_ref.g) + absf(c.b - bg_ref.b)
		# 배경 회색(#2A2A2A 부근)만 투명화하고 순수 검은 외곽선(v < 0.11)은 보존
		if dist < 0.20 and c.v > 0.11 and c.v < 0.36:
			img.set_pixel(pt.x, pt.y, Color(0, 0, 0, 0))
			queue.append(Vector2i(pt.x + 1, pt.y))
			queue.append(Vector2i(pt.x - 1, pt.y))
			queue.append(Vector2i(pt.x, pt.y + 1))
			queue.append(Vector2i(pt.x, pt.y - 1))


func _find_horizontal_bands(img: Image, w: int, h: int) -> Array[Vector2i]:
	var bands: Array[Vector2i] = []
	var in_band := false
	var start_y := 0
	for y in range(h):
		var has_opaque := false
		for x in range(w):
			if img.get_pixel(x, y).a > 0.1:
				has_opaque = true
				break
		if has_opaque and not in_band:
			in_band = true
			start_y = y
		elif not has_opaque and in_band:
			in_band = false
			if y - start_y >= 24:
				bands.append(Vector2i(start_y, y - 1))
	if in_band and (h - start_y >= 24):
		bands.append(Vector2i(start_y, h - 1))
	return bands


func _slice_row_sprites(img: Image, y_band: Vector2i, w: int) -> Array[AtlasTexture]:
	var result: Array[AtlasTexture] = []
	var in_col := false
	var start_x := 0
	for x in range(w):
		var has_opaque := false
		for y in range(y_band.x, y_band.y + 1):
			if img.get_pixel(x, y).a > 0.1:
				has_opaque = true
				break
		if has_opaque and not in_col:
			in_col = true
			start_x = x
		elif not has_opaque and in_col:
			in_col = false
			if x - start_x >= 20:
				var tex := _make_trimmed_atlas(img, start_x, x - 1, y_band.x, y_band.y)
				if tex != null:
					result.append(tex)
	if in_col and (w - start_x >= 20):
		var tex := _make_trimmed_atlas(img, start_x, w - 1, y_band.x, y_band.y)
		if tex != null:
			result.append(tex)
	return result


func _make_trimmed_atlas(img: Image, x0: int, x1: int, y0: int, y1: int) -> AtlasTexture:
	var min_x := x1
	var max_x := x0
	var min_y := y1
	var max_y := y0
	var found := false
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			if img.get_pixel(x, y).a > 0.1:
				found = true
				min_x = mini(min_x, x)
				max_x = maxi(max_x, x)
				min_y = mini(min_y, y)
				max_y = maxi(max_y, y)
	if not found:
		return null
	var atlas := AtlasTexture.new()
	atlas.atlas = atlas_texture
	atlas.region = Rect2(min_x, min_y, max_x - min_x + 1, max_y - min_y + 1)
	return atlas
