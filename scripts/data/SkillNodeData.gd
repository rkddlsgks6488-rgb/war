class_name SkillNodeData
extends Resource
## 국가 스킬트리(테크트리) 노드 데이터 및 경로 의존성(Path Dependency) 정의

enum Category {
	ECONOMY = 0,          ## A. 경제 체제 테크트리
	SOCIO_MILITARY = 1    ## B. 정치·사회·군사 테크트리
}

enum Branch {
	## A. 경제 체제 (3루트)
	ECO_PEACE_TRADE = 0,      ## 1. 평화 교역
	ECO_WELFARE = 1,          ## 2. 복지 내수
	ECO_WAR_CONTROL = 2,      ## 3. 전시 통제
	
	## B. 정치·사회·군사 (3루트)
	MIL_FORCES = 3,           ## 1. 군사력
	POL_PROPAGANDA = 4,       ## 2. 정치·여론
	DIP_PEACE = 5             ## 3. 평화·외교
}

@export var id: String = ""
@export var title: String = ""
@export var category: Category = Category.ECONOMY
@export var branch: Branch = Branch.ECO_PEACE_TRADE
@export var tier: int = 1  ## 1, 2, 3단계
@export var cost_pp: int = 1
@export var prerequisite_id: String = ""
@export var summary: String = ""
@export var detail_effect: String = ""

## 수치 및 특수 플래그
@export var gold_tick_bonus: int = 0
@export var pop_tick_bonus: int = 0
@export var happiness_bonus: float = 0.0
@export var triggers_path_lock: bool = false          ## 군사력/정치·여론 2단계 이상 여부
@export var locked_by_authoritarian_path: bool = false ## 경로 의존성으로 잠기는 평화/복지 3단계 여부
@export var is_fake_happiness_gimmick: bool = false   ## [철권 통치] 가짜 행복지수 90%+ 표시 기믹
@export var triggers_global_pollution: bool = false   ## [전략 병기] 전 세계 수입 반감 기믹
@export var triggers_peace_union_vote: bool = false   ## [대륙 평화 연합] 과반수 해금 시 평화 엔딩


static func build_all_skill_nodes() -> Dictionary:
	var nodes: Dictionary = {}
	
	# =========================================================================
	# A. 경제 체제 테크트리 (3루트 × 3단계)
	# =========================================================================
	# 1. 평화 교역 루트
	nodes["eco_trade_1"] = _make(
		"eco_trade_1", "1단계: 항구·도로 개방", Category.ECONOMY, Branch.ECO_PEACE_TRADE, 1, 1, "",
		"기본 수입 증가 (+15 골드/틱)",
		"국경 도로와 해안 항구를 개방하여 기본 교역 수입을 얻습니다.",
		{"gold_tick_bonus": 15}
	)
	nodes["eco_trade_2"] = _make(
		"eco_trade_2", "2단계: 국제 무역 협정", Category.ECONOMY, Branch.ECO_PEACE_TRADE, 2, 1, "eco_trade_1",
		"평화 상태인 인접국 수에 비례해 추가 수입 (+12 골드/평화 인접국)",
		"이웃 나라와 평화를 유지할수록 무역선과 기차가 활발히 오가며 수입이 급증합니다.",
		{"gold_tick_bonus": 10}
	)
	nodes["eco_trade_3"] = _make(
		"eco_trade_3", "3단계: 글로벌 경제 허브", Category.ECONOMY, Branch.ECO_PEACE_TRADE, 3, 2, "eco_trade_2",
		"전체 수입 2배 증가 (단, 전쟁 선포 시 즉시 붕괴하여 무역 수입 0)",
		"대륙의 무역 중심지가 되어 막대한 부를 누리지만, 전쟁에 휘말리는 순간 교역망이 즉시 붕괴합니다.",
		{"gold_tick_bonus": 25}
	)

	# 2. 복지 내수 루트
	nodes["eco_welfare_1"] = _make(
		"eco_welfare_1", "1단계: 기초 생계 보장", Category.ECONOMY, Branch.ECO_WELFARE, 1, 1, "",
		"행복지수 +10%, 인구 자연 증가량 상승",
		"모든 주민의 최소 생계를 보장하여 인구와 행복도가 안정적으로 자라납니다.",
		{"pop_tick_bonus": 25, "happiness_bonus": 10.0}
	)
	nodes["eco_welfare_2"] = _make(
		"eco_welfare_2", "2단계: 무상 교육·의료", Category.ECONOMY, Branch.ECO_WELFARE, 2, 1, "eco_welfare_1",
		"행복지수 +25%, 반전 시위 발생 확률 0%",
		"학교와 병원을 무상으로 보급하여 시민들의 삶의 질을 높이고 사회 갈등을 예방합니다.",
		{"pop_tick_bonus": 40, "happiness_bonus": 25.0}
	)
	nodes["eco_welfare_3"] = _make(
		"eco_welfare_3", "3단계: 지속가능한 복지국가", Category.ECONOMY, Branch.ECO_WELFARE, 3, 2, "eco_welfare_2",
		"행복지수 100% 고정, 인구·산업 동반 성장 (+30 골드/틱, +80 인구/틱)",
		"투명하고 건강한 복지 사회를 완성하여 인구와 경제가 함께 번영합니다. (군사/선동 2단계 이상 시 잠금)",
		{
			"gold_tick_bonus": 30,
			"pop_tick_bonus": 80,
			"happiness_bonus": 100.0,
			"locked_by_authoritarian_path": true
		}
	)

	# 3. 전시 통제 루트
	nodes["eco_war_1"] = _make(
		"eco_war_1", "1단계: 중화학 공업", Category.ECONOMY, Branch.ECO_WAR_CONTROL, 1, 1, "",
		"육군·해군 생산 및 유지 비용 20% 할인",
		"제철소와 군수 공장을 세워 군사 유닛 무장 비용을 절감합니다.",
		{"gold_tick_bonus": 10}
	)
	nodes["eco_war_2"] = _make(
		"eco_war_2", "2단계: 국가 총동원령", Category.ECONOMY, Branch.ECO_WAR_CONTROL, 2, 1, "eco_war_1",
		"복지 강제 삭감(행복 -15%) -> 군사 예산 +40 골드/틱",
		"민간 복지와 생필품 예산을 강제로 깎아 군사 자금으로 돌립니다.",
		{"gold_tick_bonus": 40, "happiness_bonus": -15.0}
	)
	nodes["eco_war_3"] = _make(
		"eco_war_3", "3단계: 군산복합체", Category.ECONOMY, Branch.ECO_WAR_CONTROL, 3, 2, "eco_war_2",
		"전쟁 중일 때만 막대한 수입(+80 골드/틱), 평화 시 적자(-35 골드/틱)로 파산 위기",
		"전쟁이 멈추면 국가 경제가 파산하는 역설적인 군수 경제 체제에 갇힙니다.",
		{}
	)

	# =========================================================================
	# B. 정치·사회·군사 테크트리 (3루트 × 3단계)
	# =========================================================================
	# 1. 군사력 루트
	nodes["mil_force_1"] = _make(
		"mil_force_1", "1단계: 상비군 창설", Category.SOCIO_MILITARY, Branch.MIL_FORCES, 1, 1, "",
		"육군 징집 활성화 (징집 시 인구 소모)",
		"청년 인구를 징집하여 국경을 넘어 진격할 수 있는 정규 육군을 편성합니다.",
		{}
	)
	nodes["mil_force_2"] = _make(
		"mil_force_2", "2단계: 입체 작전 (해군·공군)", Category.SOCIO_MILITARY, Branch.MIL_FORCES, 2, 1, "mil_force_1",
		"해군(무역 봉쇄) 및 공군(고비용, 적 영토 즉시 '완전 폐허'화) 해금 [평화·복지 3단계 영구 잠금]",
		"해상을 봉쇄하는 해군과 적 영토를 단숨에 잿더미 폐허로 만드는 폭격기를 운용합니다.",
		{"triggers_path_lock": true}
	)
	nodes["mil_force_3"] = _make(
		"mil_force_3", "3단계: 전략 병기", Category.SOCIO_MILITARY, Branch.MIL_FORCES, 3, 2, "mil_force_2",
		"광역 타격 해금 (해금 즉시 전 세계 환경오염으로 모든 국가 수입 50% 반감)",
		"대량살상 전략 병기를 배치합니다. 해금하는 순간 대륙 전체의 생태계와 경제가 오염됩니다.",
		{"triggers_path_lock": true, "triggers_global_pollution": true}
	)

	# 2. 정치·여론 루트
	nodes["pol_prop_1"] = _make(
		"pol_prop_1", "1단계: 언론 장악", Category.SOCIO_MILITARY, Branch.POL_PROPAGANDA, 1, 1, "",
		"'정치적 선동' 액션 해금 (지지율·행복 임시 +20%, 3년간 '평화 외교' 잠금)",
		"외부의 적을 만들어 시민들의 불만을 돌리지만, 3년 동안 이웃과 평화 외교를 할 수 없게 됩니다.",
		{}
	)
	nodes["pol_prop_2"] = _make(
		"pol_prop_2", "2단계: 애국주의 검열", Category.SOCIO_MILITARY, Branch.POL_PROPAGANDA, 2, 1, "pol_prop_1",
		"전사자 및 인구 감소로 인한 행복지수 하락 무시 [평화·복지 3단계 영구 잠금]",
		"전쟁 피해 소식을 검열하여 전사자가 늘어나도 반전 여론이 즉시 폭발하지 않게 억누릅니다.",
		{"triggers_path_lock": true}
	)
	nodes["pol_prop_3"] = _make(
		"pol_prop_3", "3단계: 철권 통치", Category.SOCIO_MILITARY, Branch.POL_PROPAGANDA, 3, 2, "pol_prop_2",
		"HUD 행복지수가 항상 90~99%로 표시됨 (숨김 기믹: 멸망 또는 최종 영수증에서 실제 수치 폭로)",
		"통계를 조작하여 화면에는 완벽한 행복 국가로 표시되지만, 그 아래에서 실제 민심은 처참히 무너집니다.",
		{"triggers_path_lock": true, "is_fake_happiness_gimmick": true}
	)

	# 3. 평화·외교 루트
	nodes["dip_peace_1"] = _make(
		"dip_peace_1", "1단계: 문화 교류", Category.SOCIO_MILITARY, Branch.DIP_PEACE, 1, 1, "",
		"인접국 불신 초기화 및 '문화 축제 개최' 효율 강화",
		"음악, 예술, 학생 교류를 통해 국경의 경계심을 허물고 신뢰를 쌓습니다.",
		{"happiness_bonus": 8.0}
	)
	nodes["dip_peace_2"] = _make(
		"dip_peace_2", "2단계: 불가침 조약", Category.SOCIO_MILITARY, Branch.DIP_PEACE, 2, 1, "dip_peace_1",
		"조약 체결국 간 상호 공격 불가 및 공동 프로젝트 보너스 +50%",
		"서로 무력을 사용하지 않기로 국제법적 약속을 맺고 국경에 평화 시설을 세웁니다.",
		{"happiness_bonus": 12.0}
	)
	nodes["dip_peace_3"] = _make(
		"dip_peace_3", "3단계: 대륙 평화 연합", Category.SOCIO_MILITARY, Branch.DIP_PEACE, 3, 2, "dip_peace_2",
		"생존 참여국 과반수 해금 시 전 대륙 전쟁 불가 및 <푸른 왕관> 평화 엔딩 달성",
		"대륙의 나라들이 무기를 내려놓고 평화 연합을 출범시킵니다. (군사/선동 2단계 이상 시 잠금)",
		{
			"happiness_bonus": 20.0,
			"locked_by_authoritarian_path": true,
			"triggers_peace_union_vote": true
		}
	)

	return nodes


static func _make(
	p_id: String,
	p_title: String,
	p_cat: Category,
	p_branch: Branch,
	p_tier: int,
	p_cost: int,
	p_prereq: String,
	p_summary: String,
	p_detail: String,
	p_flags: Dictionary
) -> SkillNodeData:
	var node := SkillNodeData.new()
	node.id = p_id
	node.title = p_title
	node.category = p_cat
	node.branch = p_branch
	node.tier = p_tier
	node.cost_pp = p_cost
	node.prerequisite_id = p_prereq
	node.summary = p_summary
	node.detail_effect = p_detail
	
	node.gold_tick_bonus = p_flags.get("gold_tick_bonus", 0)
	node.pop_tick_bonus = p_flags.get("pop_tick_bonus", 0)
	node.happiness_bonus = p_flags.get("happiness_bonus", 0.0)
	node.triggers_path_lock = p_flags.get("triggers_path_lock", false)
	node.locked_by_authoritarian_path = p_flags.get("locked_by_authoritarian_path", false)
	node.is_fake_happiness_gimmick = p_flags.get("is_fake_happiness_gimmick", false)
	node.triggers_global_pollution = p_flags.get("triggers_global_pollution", false)
	node.triggers_peace_union_vote = p_flags.get("triggers_peace_union_vote", false)
	return node
