class_name ThemeProfile
extends Resource
## 나라별 4가지 테마(Archetype)의 평화/전쟁/멸망 UI 및 연출 프로필

enum Archetype {
	AGRI_WELFARE = 0,       ## 1. 농업·복지형 (평화/일상)
	INDUSTRY_WAR = 1,       ## 2. 산업·전시통제형 (중공업/군수)
	TECH_TRADE = 2,         ## 3. 기술·무역형 (사이버/교역)
	PROPAGANDA_REGIME = 3   ## 4. 정치선동·독재형 (프로파간다)
}

@export var archetype: Archetype = Archetype.AGRI_WELFARE
@export var theme_name: String = ""
@export var subtitle: String = ""

## 색상 팔레트 (Nearest 픽셀 테마용)
@export var primary_color: Color = Color(0.35, 0.72, 0.38)
@export var border_color: Color = Color(0.55, 0.38, 0.22)
@export var panel_bg_color: Color = Color(0.95, 0.91, 0.81)
@export var war_sky_color: Color = Color(0.65, 0.15, 0.12)
@export var ruin_tint_color: Color = Color(0.28, 0.27, 0.26)

## 전쟁 돌입 시 경고 UI 데이터
@export var war_alert_title: String = ""
@export var war_alert_visual_cue: String = ""
@export var war_alert_sfx_id: String = ""
@export var war_frame_style: String = ""
@export var war_narration: String = ""

## 멸망(파산/인구 고갈/점령) 시 패배 UI 데이터
@export var collapse_title: String = ""
@export var collapse_visual_desc: String = ""
@export var collapse_frame_style: String = ""
@export var collapse_quote: String = ""
@export var has_fake_happiness_glitch: bool = false


static func create_preset(type: Archetype) -> ThemeProfile:
	var p := ThemeProfile.new()
	p.archetype = type
	
	match type:
		Archetype.AGRI_WELFARE:
			p.theme_name = "농업·복지형"
			p.subtitle = "평화와 일상의 공동체"
			p.primary_color = Color("#58B863")
			p.border_color = Color("#7A5230")
			p.panel_bg_color = Color("#F5E9D0")
			p.war_sky_color = Color("#8F1D1D")
			p.ruin_tint_color = Color("#3F3A36")
			
			p.war_alert_title = "[공습 경보] 마을 대피 사이렌 발령!"
			p.war_alert_visual_cue = "붉게 물든 하늘 + 마을 대피 사이렌 + 흔들리는 나무 프레임"
			p.war_alert_sfx_id = "siren_village_bell"
			p.war_frame_style = "shaking_wood_frame"
			p.war_narration = "아이들의 웃음소리가 멈추고 대피 사이렌이 들판을 뒤덮습니다..."
			
			p.collapse_title = "일상의 붕괴 — 불탄 밀밭과 멈춘 풍차"
			p.collapse_visual_desc = "불탄 황금빛 밀밭, 날개가 부러져 멈춘 풍차, 찢어진 양피지 종이 창"
			p.collapse_frame_style = "torn_paper_window"
			p.collapse_quote = "\"우리가 지키려던 평범한 내일이 사라졌습니다.\""
			p.has_fake_happiness_glitch = false

		Archetype.INDUSTRY_WAR:
			p.theme_name = "산업·전시통제형"
			p.subtitle = "중공업과 강철의 군수 체제"
			p.primary_color = Color("#7C8894")
			p.border_color = Color("#3D454D")
			p.panel_bg_color = Color("#D6D9DC")
			p.war_sky_color = Color("#732018")
			p.ruin_tint_color = Color("#2C2E30")
			
			p.war_alert_title = "[전시 총동원] 적색 비상등 점등!"
			p.war_alert_visual_cue = "붉은 비상등 철제 패널 + 과부하로 회전하는 톱니바퀴"
			p.war_alert_sfx_id = "metal_klaxon_gear"
			p.war_frame_style = "red_beacon_iron_panel"
			p.war_narration = "모든 공장이 무기 생산 라인으로 전환됩니다. 톱니바퀴가 과열됩니다!"
			
			p.collapse_title = "가동 중단 — 멈춘 굴뚝과 녹슨 탱크"
			p.collapse_visual_desc = "연기가 꺼진 거대한 굴뚝, 들판에 버려진 녹슨 탱크, 금 간 강철판 UI"
			p.collapse_frame_style = "cracked_steel_plate"
			p.collapse_quote = "\"무기는 가득하지만, 이제 그것을 들 사람이 없습니다.\""
			p.has_fake_happiness_glitch = false

		Archetype.TECH_TRADE:
			p.theme_name = "기술·무역형"
			p.subtitle = "사이버 네트워크와 해상 교역 허브"
			p.primary_color = Color("#38A3E0")
			p.border_color = Color("#1F4E78")
			p.panel_bg_color = Color("#E4F2FA")
			p.war_sky_color = Color("#4B1535")
			p.ruin_tint_color = Color("#1B2632")
			
			p.war_alert_title = "[SYSTEM ERROR] 교역망 단절 및 전술 경보"
			p.war_alert_visual_cue = "화면 글리치(노이즈) + 시스템 에러 팝업 + 끊어지는 무역선 항로"
			p.war_alert_sfx_id = "digital_glitch_alarm"
			p.war_frame_style = "cyber_glitch_monitor"
			p.war_narration = "경고! 국제 교역 네트워크가 붕괴하고 통신망에 심각한 노이즈가 발생합니다!"
			
			p.collapse_title = "FATAL ERROR — NO SIGNAL"
			p.collapse_visual_desc = "금이 간 픽셀 모니터, 붉고 푸른 블루스크린(NO SIGNAL), 침몰한 무역선"
			p.collapse_frame_style = "broken_crt_bluescreen"
			p.collapse_quote = "\"가장 앞선 기술이 가장 빠른 파멸을 불렀습니다.\""
			p.has_fake_happiness_glitch = false

		Archetype.PROPAGANDA_REGIME:
			p.theme_name = "정치선동·독재형"
			p.subtitle = "프로파간다와 통제된 광기"
			p.primary_color = Color("#C94A38")
			p.border_color = Color("#591914")
			p.panel_bg_color = Color("#EFE0D5")
			p.war_sky_color = Color("#990F0F")
			p.ruin_tint_color = Color("#2A1F1F")
			
			p.war_alert_title = "[특별 성명] 위대한 진격의 나팔이 울린다!"
			p.war_alert_visual_cue = "붉은 확성기 진동 + 거대한 선전 포스터 배너 강제 팝업"
			p.war_alert_sfx_id = "megaphone_march_horn"
			p.war_frame_style = "propaganda_banner_frame"
			p.war_narration = "확성기가 승리를 외치지만, 거리에는 침묵과 두려움이 감돕니다..."
			
			p.collapse_title = "진실의 폭로 — 찢겨진 선전 포스터"
			p.collapse_visual_desc = "불타며 찢기는 선전 포스터, 조작된 '행복지수 99%'가 깨지며 '0%'로 추락하는 글리치"
			p.collapse_frame_style = "peeling_poster_glitch"
			p.collapse_quote = "\"거짓말로 쌓은 성은 진실 앞에서 무너졌습니다.\""
			p.has_fake_happiness_glitch = true

	return p


static func get_all_presets() -> Dictionary:
	return {
		Archetype.AGRI_WELFARE: create_preset(Archetype.AGRI_WELFARE),
		Archetype.INDUSTRY_WAR: create_preset(Archetype.INDUSTRY_WAR),
		Archetype.TECH_TRADE: create_preset(Archetype.TECH_TRADE),
		Archetype.PROPAGANDA_REGIME: create_preset(Archetype.PROPAGANDA_REGIME),
	}
