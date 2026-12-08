class_name CityExtraSpriteBank
extends RefCounted
## 도로·강·공원 타일(city_roads.jpg), 차량·군용차(city_vehicles.jpg), 폭발·화염·연기 VFX(city_vfx.jpg)
## 3종 시트를 외곽 BFS Flood-Fill 투명화 + 행별 자동 슬라이싱으로 로드합니다.

const ROADS_PATH: String = "res://assets/sprites/city_roads.jpg"
const VEHICLES_PATH: String = "res://assets/sprites/city_vehicles.jpg"
const VFX_PATH: String = "res://assets/sprites/city_vfx.jpg"

## 도로·다리·공원 타일
var road_tiles: Array[AtlasTexture] = []      ## Row 0: 수평/수직/코너/십자/횡단보도/구덩이도로
var bridge_tiles: Array[AtlasTexture] = []    ## Row 1: 수평다리/수직다리/부서진다리/강물/제방
var plaza_tiles: Array[AtlasTexture] = []     ## Row 2: 도로끝/광장/주차장/파괴된도로
var park_tiles: Array[AtlasTexture] = []      ## Row 3: 산책로/숲/나무/분수대/벤치/검게탄공원

## 차량
var military_vehicles: Array[AtlasTexture] = [] ## Row 0: 탱크, 장갑차, 로켓트럭, 험비, 정찰차
var rescue_vehicles: Array[AtlasTexture] = []   ## Row 1: 구급차, 소방차, 경찰차, 군트럭, 화물트럭
var civil_vehicles: Array[AtlasTexture] = []    ## Row 2: 승용차2종, SUV, 시내버스, 배송트럭
var wrecked_vehicles: Array[AtlasTexture] = []  ## Row 3: 불타고 파괴된 탱크, 장갑차, 트럭, 승용차2종

## VFX
var vfx_explosions: Array[AtlasTexture] = []  ## Row 0: 6프레임 폭발
var vfx_flames: Array[AtlasTexture] = []      ## Row 1: 6프레임 화염
var vfx_smokes: Array[AtlasTexture] = []      ## Row 2: 연기/충격파/먼지
var vfx_missiles: Array[AtlasTexture] = []    ## Row 3: 미사일/폭탄/총구섬광/충격링/파편


func load_all() -> void:
	var road_rows := _load_and_slice_sheet(ROADS_PATH, 24, 24)
	if road_rows.size() >= 1:
		road_tiles = _inset_tile_borders(road_rows[0], 4.0)
	if road_rows.size() >= 2:
		bridge_tiles = _inset_tile_borders(road_rows[1], 3.0)
	if road_rows.size() >= 3:
		plaza_tiles = _inset_tile_borders(road_rows[2], 4.0)
	if road_rows.size() >= 4:
		park_tiles = _inset_tile_borders(road_rows[3], 4.0)

	var veh_rows := _load_and_slice_sheet(VEHICLES_PATH, 20, 20)
	if veh_rows.size() >= 1:
		military_vehicles = veh_rows[0]
	if veh_rows.size() >= 2:
		rescue_vehicles = veh_rows[1]
	if veh_rows.size() >= 3:
		civil_vehicles = veh_rows[2]
	if veh_rows.size() >= 4:
		wrecked_vehicles = veh_rows[3]

	var vfx_rows := _load_and_slice_sheet(VFX_PATH, 16, 16)
	if vfx_rows.size() >= 1:
		vfx_explosions = vfx_rows[0]
	if vfx_rows.size() >= 2:
		vfx_flames = vfx_rows[1]
	if vfx_rows.size() >= 3:
		vfx_smokes = vfx_rows[2]
	if vfx_rows.size() >= 4:
		vfx_missiles = vfx_rows[3]


func _load_and_slice_sheet(res_path: String, min_row_h: int, min_col_w: int) -> Array:
	var abs_path := ProjectSettings.globalize_path(res_path)
	var img: Image = null
	if FileAccess.file_exists(abs_path):
		img = Image.load_from_file(abs_path)
	if img == null or img.is_empty():
		var tex: Texture2D = ResourceLoader.load(res_path)
		if tex == null:
			return []
		img = tex.get_image()
	if img == null or img.is_empty():
		return []

	img = img.duplicate()
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	_remove_background_flood_fill(img)

	var atlas_tex := ImageTexture.create_from_image(img)
	var w := img.get_width()
	var h := img.get_height()
	var bands := _find_horizontal_bands(img, w, h, min_row_h)

	var rows: Array = []
	for band: Vector2i in bands:
		rows.append(_slice_row_sprites(img, atlas_tex, band, w, min_col_w))
	return rows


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
		if dist < 0.20 and c.v > 0.11 and c.v < 0.38:
			img.set_pixel(pt.x, pt.y, Color(0, 0, 0, 0))
			queue.append(Vector2i(pt.x + 1, pt.y))
			queue.append(Vector2i(pt.x - 1, pt.y))
			queue.append(Vector2i(pt.x, pt.y + 1))
			queue.append(Vector2i(pt.x, pt.y - 1))


func _find_horizontal_bands(img: Image, w: int, h: int, min_h: int) -> Array[Vector2i]:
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
			if y - start_y >= min_h:
				bands.append(Vector2i(start_y, y - 1))
	if in_band and (h - start_y >= min_h):
		bands.append(Vector2i(start_y, h - 1))
	return bands


func _slice_row_sprites(img: Image, atlas_tex: ImageTexture, y_band: Vector2i, w: int, min_w: int) -> Array[AtlasTexture]:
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
			if x - start_x >= min_w:
				var tex := _make_trimmed_atlas(img, atlas_tex, start_x, x - 1, y_band.x, y_band.y)
				if tex != null:
					result.append(tex)
	if in_col and (w - start_x >= min_w):
		var tex := _make_trimmed_atlas(img, atlas_tex, start_x, w - 1, y_band.x, y_band.y)
		if tex != null:
			result.append(tex)
	return result


func _make_trimmed_atlas(img: Image, atlas_tex: ImageTexture, x0: int, x1: int, y0: int, y1: int) -> AtlasTexture:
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
	atlas.atlas = atlas_tex
	atlas.region = Rect2(min_x, min_y, max_x - min_x + 1, max_y - min_y + 1)
	return atlas


func _inset_tile_borders(tiles: Array[AtlasTexture], inset_px: float) -> Array[AtlasTexture]:
	for t: AtlasTexture in tiles:
		if t != null and t.region.size.x > inset_px * 3.0 and t.region.size.y > inset_px * 3.0:
			t.region = t.region.grow(-inset_px)
	return tiles
