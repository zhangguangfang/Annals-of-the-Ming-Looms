extends RefCounted

## 独立的拟音表，使用 scripts_tools/render_foley.py 离线制作的短音效。
const CLIPS := [
	"tap", "tab", "page", "open", "close", "confirm", "reject", "time", "decree", "cloth",
	"field", "leaves", "person", "stone", "mill", "water", "dock", "warehouse", "grain",
	"pagoda_start", "pagoda_finish", "garden_start", "garden_finish",
	"temple_start", "temple_finish", "city_god_start", "city_god_finish",
	"home", "loom", "snip", "dye", "coins", "forge", "bell", "build", "complete", "demolish",
]


static func building(id: String) -> String:
	match id:
		"grain_field", "wheat_field": return "field"
		"ramie_field", "cotton_field", "silkworm_house", "mulberry_field", "forest": return "leaves"
		"mill": return "mill"
		"warehouse": return "warehouse"
		"official_granary": return "grain"
		"road", "wall", "gate", "rocks": return "stone"
		"bridge", "river_dock": return "dock"
		"scenic_canal", "plain_canal", "silk_wash": return "water"
		"dye_workshop": return "dye"
		"loom", "jacquard_loom", "spinning_hall", "kesi_workshop": return "loom"
		"embroidery_workshop", "embroidery_tailor", "tailor_v2", "yongle_tailor": return "snip"
		"gold_silver", "market_stalls", "silk_market": return "coins"
		"blacksmith", "porcelain_workshop": return "forge"
		"academy", "painter", "ink_workshop": return "page"
		"temple", "pagoda": return "bell"
		"garden": return "leaves"
		"city_god": return "grain"
		"office": return "decree"
		_: return "home"


static func button(b: BaseButton, game) -> String:
	# 优先按控件身份判断，动态生成的按钮可用 sfx 元数据指定音色。
	if b.has_meta("sfx"):
		return String(b.get_meta("sfx"))
	if b == game.speed_seal or b == game.fast_forward or b == game.era_forward or b == game.day_night_btn:
		return "time"
	if b == game.court_launcher or b == game.court_action_btn or b == game.court_fabric_btn:
		return "decree"
	if b == game.build_launcher:
		return "open"
	if b.has_meta("building_id") or b is CheckBox:
		return "tab"
	var caption: String = b.text.strip_edges() if b is Button else b.tooltip_text
	if caption.begins_with("关闭") or caption.begins_with("收起") or caption in ["合卷", "返回", "取消", "跳过序章", "×"]:
		return "close"
	if caption in ["上页", "下页", "上一页", "下一页", "典藏"] or caption.begins_with("查看"):
		return "page"
	if caption.begins_with("确认") or caption.contains("落印") or game.modal_host.is_ancestor_of(b):
		return "confirm"
	if b == game.market_grain_btn or b in game.market_buttons.values():
		return "coins"
	if game.desk_modal.is_ancestor_of(b):
		return "cloth"
	if b in game.cat_btns.values() or b in game.drawer_tab_btns.values():
		return "tab"
	return "tap"
