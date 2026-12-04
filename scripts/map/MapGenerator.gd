class_name MapGenerator
extends RefCounted
## 참여 인원수(N = 2~40명)에 맞춰 거대한 2D 픽셀 대륙(육지+해안선+바다)을 생성하고
## Lloyd 완화 보로노이(Voronoi) 분할 방식으로 N개 국가 영토와 인접 그래프를 자동 생성합니다.

const GRID_WIDTH: int = 160
const GRID_HEIGHT: int = 100
const CELL_PIXEL_SIZE: int = 16  ## 전체 월드 크기: 2560 x 1600 픽셀

enum TerrainType {
	DEEP_OCEAN = 0,
	COASTAL_WATER = 1,
	LAND = 2
}

## 대륙 국가 이름 풀 (최대 40개국)
const DEFAULT_NATION_NAMES: Array[String] = [
	"솔라리스", "베르단트", "아우로라", "아이언포지", "크림슨베일",
	"에메랄드만", "실버윈드", "골든하베스트", "블루하버", "스톰피크",
	"앰버필드", "네오폴리스", "프로스트가드", "선셋벨리", "제이드코스트",
	"문라이트", "레드클리프", "스타폴", "오크하트", "사파이어",
	"코발트리지", "그린메도우", "아이보리타워", "브론즈게이트", "미스트우드",
	"크리스탈베이", "도운브레이크", "스카이헤이븐", "플레임리지", "화이트스톤",
	"리버데일", "선플라워", "마운틴뷰", "오션브리즈", "골드코스트",
	"실버레이크", "파인포레스트", "로즈가든", "스타라이트", "피스헤이븐"
]


## N(2~40)개의 국가 영토 및 대륙 지형 데이터를 생성하여 반환합니다.
static func generate_continent(
	nation_count: int,
	rng_seed: int = 20261124
) -> Dictionary:
	var count := clampi(nation_count, 2, 40)
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed

	# 1. 거대 대륙(육지 + 해안선 + 바다) 지형 마스크 생성
	var terrain_grid: Array = [] # [y][x] -> TerrainType
	var land_cells: Array[Vector2i] = []
	
	var noise := FastNoiseLite.new()
	noise.seed = rng_seed
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.028
	noise.fractal_octaves = 3

	var center := Vector2(GRID_WIDTH * 0.5, GRID_HEIGHT * 0.5)
	var radius_x := GRID_WIDTH * 0.43
	var radius_y := GRID_HEIGHT * 0.42

	for y in range(GRID_HEIGHT):
		var row: Array[int] = []
		row.resize(GRID_WIDTH)
		for x in range(GRID_WIDTH):
			var nx := (float(x) - center.x) / radius_x
			var ny := (float(y) - center.y) / radius_y
			# 타원형 대륙 중심부 + 가장자리 만/반도 굴곡 노이즈
			var dist_sq := nx * nx + ny * ny
			var n_val := noise.get_noise_2d(float(x), float(y)) * 0.38
			var elevation := 1.0 - dist_sq + n_val
			
			if elevation > 0.18:
				row[x] = TerrainType.LAND
				land_cells.append(Vector2i(x, y))
			elif elevation > 0.02:
				row[x] = TerrainType.COASTAL_WATER
			else:
				row[x] = TerrainType.DEEP_OCEAN
		terrain_grid.append(row)

	# 2. N개의 초기 보로노이 시드(수도 후보)를 육지 셀 위에 고르게 배치
	var seeds: Array[Vector2] = _initialize_spread_seeds(count, land_cells, rng)

	# 3. Lloyd 완화 (2회 반복하여 영토 크기를 균등하게 정렬)
	var owner_grid: Array = []
	for _iter in range(2):
		owner_grid = _assign_cells_to_seeds(terrain_grid, seeds)
		seeds = _recompute_centroids(count, owner_grid, seeds)

	owner_grid = _assign_cells_to_seeds(terrain_grid, seeds)

	# 4. NationData 인스턴스 생성 및 인접국/해안선 판별
	var nations: Dictionary = {}
	for i in range(count):
		var nation := NationData.new()
		var n_name := DEFAULT_NATION_NAMES[i % DEFAULT_NATION_NAMES.size()]
		var arch := int(i % 4) as ThemeProfile.Archetype
		nation.setup_nation(i, n_name, "모둠/학생 %d" % (i + 1), arch)
		nation.capital_position = (seeds[i] + Vector2(0.5, 0.5)) * float(CELL_PIXEL_SIZE)
		nations[i] = nation

	# 5. 셀 할당, 육로 인접국(neighbor_ids), 해안 여부(is_coastal), 국경 좌표 추출
	var border_cells_by_pair: Dictionary = {} # "minId_maxId" -> Array[Vector2]
	var dirs: Array[Vector2i] = [
		Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)
	]

	for y in range(GRID_HEIGHT):
		for x in range(GRID_WIDTH):
			var owner_id: int = owner_grid[y][x]
			if owner_id < 0:
				continue
			var nation: NationData = nations[owner_id]
			var cell := Vector2i(x, y)
			nation.territory_cells.append(cell)

			for d: Vector2i in dirs:
				var nx := x + d.x
				var ny := y + d.y
				if nx < 0 or nx >= GRID_WIDTH or ny < 0 or ny >= GRID_HEIGHT:
					continue
				var n_terrain: int = terrain_grid[ny][nx]
				if n_terrain != TerrainType.LAND:
					nation.is_coastal = true
				else:
					var other_id: int = owner_grid[ny][nx]
					if other_id >= 0 and other_id != owner_id:
						if not nation.neighbor_ids.has(other_id):
							nation.neighbor_ids.append(other_id)
						var a := mini(owner_id, other_id)
						var b := maxi(owner_id, other_id)
						var pair_key := "%d_%d" % [a, b]
						if not border_cells_by_pair.has(pair_key):
							border_cells_by_pair[pair_key] = []
						(border_cells_by_pair[pair_key] as Array).append(
							Vector2(x + 0.5 + d.x * 0.5, y + 0.5 + d.y * 0.5) * float(CELL_PIXEL_SIZE)
						)

	# 6. 국경 중심점(공동 프로젝트 다리/학교/발전소 및 전투 연출 위치) 계산
	var border_midpoints: Dictionary = {}
	for pair_key: String in border_cells_by_pair.keys():
		var pts: Array = border_cells_by_pair[pair_key]
		var sum := Vector2.ZERO
		for pt: Vector2 in pts:
			sum += pt
		border_midpoints[pair_key] = sum / float(maxi(1, pts.size()))

	return {
		"grid_size": Vector2i(GRID_WIDTH, GRID_HEIGHT),
		"cell_pixel_size": CELL_PIXEL_SIZE,
		"world_pixel_size": Vector2(GRID_WIDTH * CELL_PIXEL_SIZE, GRID_HEIGHT * CELL_PIXEL_SIZE),
		"terrain_grid": terrain_grid,
		"owner_grid": owner_grid,
		"nations": nations,
		"border_midpoints": border_midpoints
	}


static func _initialize_spread_seeds(
	count: int,
	land_cells: Array[Vector2i],
	rng: RandomNumberGenerator
) -> Array[Vector2]:
	var seeds: Array[Vector2] = []
	if land_cells.is_empty():
		return seeds

	# 첫 시드는 무작위 육지 셀, 이후 시드는 가장 먼 육지 후보(Farthest Point Sampling)로 균등 분포
	var first_cell := land_cells[rng.randi_range(0, land_cells.size() - 1)]
	seeds.append(Vector2(first_cell.x, first_cell.y))

	while seeds.size() < count:
		var best_candidate := Vector2.ZERO
		var best_min_dist := -1.0
		var sample_attempts := 45
		for _s in range(sample_attempts):
			var c := land_cells[rng.randi_range(0, land_cells.size() - 1)]
			var candidate := Vector2(c.x, c.y)
			var min_d := INF
			for existing: Vector2 in seeds:
				var d := candidate.distance_squared_to(existing)
				if d < min_d:
					min_d = d
			if min_d > best_min_dist:
				best_min_dist = min_d
				best_candidate = candidate
		seeds.append(best_candidate)

	return seeds


static func _assign_cells_to_seeds(
	terrain_grid: Array,
	seeds: Array[Vector2]
) -> Array:
	var owner_grid: Array = []
	for y in range(GRID_HEIGHT):
		var row: Array[int] = []
		row.resize(GRID_WIDTH)
		for x in range(GRID_WIDTH):
			if terrain_grid[y][x] != TerrainType.LAND:
				row[x] = -1
				continue
			var pos := Vector2(x, y)
			var best_id := 0
			var best_dist := INF
			for i in range(seeds.size()):
				var d := pos.distance_squared_to(seeds[i])
				if d < best_dist:
					best_dist = d
					best_id = i
			row[x] = best_id
		owner_grid.append(row)
	return owner_grid


static func _recompute_centroids(
	count: int,
	owner_grid: Array,
	old_seeds: Array[Vector2]
) -> Array[Vector2]:
	var sums: Array[Vector2] = []
	var counts: Array[int] = []
	sums.resize(count)
	counts.resize(count)
	for i in range(count):
		sums[i] = Vector2.ZERO
		counts[i] = 0

	for y in range(GRID_HEIGHT):
		for x in range(GRID_WIDTH):
			var oid: int = owner_grid[y][x]
			if oid >= 0 and oid < count:
				sums[oid] += Vector2(x, y)
				counts[oid] += 1

	var new_seeds: Array[Vector2] = []
	new_seeds.resize(count)
	for i in range(count):
		if counts[i] > 0:
			new_seeds[i] = sums[i] / float(counts[i])
		else:
			new_seeds[i] = old_seeds[i]
	return new_seeds
