extends SceneTree

## 衣冠图鉴与名匠列传的数据层自测（不依赖场景渲染）。
## godot --headless --path game_project --script res://scripts/grid9x9_demo/ContentSelftest.gd

var failed := false
var passed := 0

const CompendiumScript := preload("res://scripts/grid9x9_demo/Compendium.gd")
const MastersScript := preload("res://scripts/grid9x9_demo/Masters.gd")


func check(ok: bool, label: String) -> void:
	if ok:
		passed += 1
		print("[PASS] ", label)
	else:
		failed = true
		printerr("[FAIL] ", label)


func _initialize() -> void:
	run.call_deferred()


func _dummy_residents() -> Array:
	return [
		{"resident_id": "weaver_1", "role": "weaver", "display_name": "顾兰娘"},
		{"resident_id": "weaver_0", "role": "weaver", "display_name": "柳青禾"},
		{"resident_id": "farmer_1", "role": "farmer", "display_name": "陈大有"},
		{"resident_id": "merchant_0", "role": "merchant", "display_name": "周承裕"},
		{"resident_id": "official_0", "role": "official", "display_name": "沈廷仪"},
		{"resident_id": "scholar_0", "role": "scholar", "display_name": "谢知远"},
		{"resident_id": "porter_0", "role": "porter", "display_name": "何顺"},
	]


func run() -> void:
	var path := "user://ming_compendium_content_selftest.json"
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var comp := CompendiumScript.new(path)
	check(comp.entries.is_empty(), "图鉴测试起点为空")

	var spec_gold := {"material": "silk", "weave": "jin", "jacquard": "cloud", "dye": "crimson", "embroidery": "embroidered_crane"}
	var sel_official := {
		"order_type": "garment", "form": "civil_round_collar", "form_label": "文武圆领补服",
		"fabric_spec": spec_gold, "pattern_label": "四合如意云", "dye_label": "茜草绯红",
		"badge_label": "三品·孔雀", "gold": true, "headwear_label": "乌纱帽", "belt_label": "金钑花", "trim_label": "玄色缘边",
	}
	var ctx_a := {
		"material_name": "丝", "weave_name": "锦 · 四合如意云", "color_name": "茜草绯红",
		"motif_name": "四合如意云", "embroidery_name": "仙鹤祥瑞绣", "category": "official",
		"era_label": "永乐 · 礼乐初定", "year": 1409, "craftsman": "织造局匠户 · 柳青禾",
		"price": 88.0, "quality": 86.0, "route": "court", "order_title": "永乐朝会",
	}
	var rec1: Dictionary = comp.record_delivery(sel_official, ctx_a)
	check(bool(rec1.get("is_new", false)) and comp.entries.size() == 1, "交付新成衣自动收录图鉴")
	var entry: Dictionary = comp.entries[0]
	check(String(entry.get("category", "")) == "official" and String(entry.get("color_name", "")) == "茜草绯红" and bool(entry.get("gold_thread", false)), "图鉴记录形制分类、染色与织金")
	check(String(entry.get("culture_intro", "")).contains("圆领") and String(entry.get("culture_intro", "")).contains("织金"), "图鉴生成文化考据与工艺说明")
	var ctx_b := ctx_a.duplicate(true)
	ctx_b["price"] = 120.0
	ctx_b["quality"] = 90.0
	ctx_b["era_label"] = "万历 · 礼奢宁俭"
	ctx_b["year"] = 1575
	var rec2: Dictionary = comp.record_delivery(sel_official, ctx_b)
	entry = comp.entries[0]
	check(not bool(rec2.get("is_new", true)) and int(entry.get("crafted_count", 0)) == 2 and int(entry.get("best_quality", 0)) == 90 and is_equal_approx(float(entry.get("highest_price", 0.0)), 120.0), "重复交付累计件数并刷新最高品质与成交价")
	check(bool(rec2.get("new_high_price", false)) and String(entry.get("last_era_label", "")).contains("万历"), "图鉴保留最近成交年代")

	var sel_civil := {
		"order_type": "garment", "form": "scholar_dao_robe", "form_label": "士人交领道袍",
		"fabric_spec": {"material": "cotton", "weave": "juan", "jacquard": "none", "dye": "blue", "embroidery": "none"},
		"pattern_label": "素面无纹", "dye_label": "蓼蓝官青", "badge_label": "无补子", "gold": false,
	}
	var ctx_c := ctx_a.duplicate(true)
	ctx_c["category"] = "civilian"
	ctx_c["color_name"] = "蓼蓝官青"
	ctx_c["price"] = 42.0
	ctx_c["quality"] = 72.0
	var rec3: Dictionary = comp.record_delivery(sel_civil, ctx_c)
	check(bool(rec3.get("is_new", false)) and comp.get_entries("official").size() == 1 and comp.get_entries("civilian").size() == 1, "图鉴按官服/民服分类归档")
	check(not comp.find_entry_for_form("scholar_dao_robe").is_empty() and comp.total_crafted_count() == 3, "图鉴可按形制查找并统计累计件数")
	var key := String(entry.get("key", ""))
	var rn: Dictionary = comp.rename_entry(key, "  御赐孔雀锦袍  ")
	check(bool(rn.get("ok", false)) and String(comp.find_entry_for_form("civil_round_collar").get("custom_name", "")) == "御赐孔雀锦袍", "图鉴藏品可自定义改名")
	var comp2 := CompendiumScript.new(path)
	check(comp2.entries.size() == 2 and String(comp2.find_entry_for_form("civil_round_collar").get("custom_name", "")) == "御赐孔雀锦袍", "图鉴改名与藏品可跨局持久化")
	comp2.reset_entry_name(key)
	var reset_entry: Dictionary = comp2.find_entry_for_form("civil_round_collar")
	check(String(reset_entry.get("custom_name", "")) == String(reset_entry.get("default_name", "")), "图鉴可恢复默认藏品名")
	check(not bool(comp2.rename_entry(key, "   ").get("ok", true)), "图鉴拒绝空白藏品名")
	comp2.clear_all(true)
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

	var residents := _dummy_residents()
	var ms := MastersScript.new()
	check(ms.masters.size() == 4 and String(ms.masters[0].get("resident_id", "")) == "weaver_1", "开局固定四位名匠并绑定沙盘居民")
	check(is_equal_approx(ms.embroidery_quality_bonus(), 0.0) and is_equal_approx(ms.civilian_revenue_multiplier(), 1.0), "未培养授职时名匠不扰动基础数值")
	check(is_equal_approx(ms.train_cost("master_weaving"), 16.0), "名匠培养费用按阶位递增")
	var tr: Dictionary = ms.train_master("master_weaving", 100.0, residents)
	check(bool(tr.get("ok", false)) and int(ms.get_master("master_weaving").get("skill_level", 0)) == 2 and is_equal_approx(float(tr.get("cost", 0.0)), 16.0), "培养名匠升阶并返回耗银")
	check(not bool(ms.train_master("master_weaving", 2.0, residents).get("ok", true)), "库银不足不能培养名匠")
	var eligible: Array = ms.eligible_apprentices("master_weaving", residents)
	check(eligible.size() >= 2 and not eligible.any(func(p): return String(p.role) == "official" or String(p.resident_id) in ["weaver_0", "weaver_1", "merchant_0", "farmer_1"]), "择徒排除官员与其他名匠")
	var ap: Dictionary = ms.assign_apprentice("master_weaving", "scholar_0", residents)
	check(bool(ap.get("ok", false)) and String(ms.get_master("master_weaving").get("apprentice_resident_id", "")) == "scholar_0" and int(ms.get_master("master_weaving").get("apprentice_progress", 0)) == 20, "名匠收徒建立师徒关系")
	ms.record_resident_work("weaver_0", "", "")
	ms.record_resident_work("weaver_0", "", "")
	ms.record_resident_work("scholar_0", "", "")
	var wm: Dictionary = ms.get_master("master_weaving")
	check(int(wm.get("field_exp", 0)) == 2 and int(wm.get("apprentice_progress", 0)) == 47, "名匠与弟子参与坊中差事会推进历练和传艺")
	var chief_res: Dictionary = ms.set_chief_post("master_weaving", "weaving_chief", residents)
	check(bool(chief_res.get("ok", false)) and ms.silk_save_chance() > 0.0 and ms.summary_line().contains("丝料节耗"), "授予织造匠首后节耗加成生效")
	var move_res: Dictionary = ms.set_chief_post("master_embroidery", "weaving_chief", residents)
	check(bool(move_res.get("ok", false)) and String(ms.get_master("master_weaving").get("chief_post", "")).is_empty() and String(ms.get_master("master_embroidery").get("chief_post", "")) == "weaving_chief", "同一匠首职位只能由一位名匠担任")
	ms.set_chief_post("master_embroidery", "", residents)
	ms.set_chief_post("master_weaving", "weaving_chief", residents)
	ms.train_master("master_commerce", 100.0, residents)
	ms.set_chief_post("master_commerce", "commerce_chief", residents)
	check(ms.civilian_revenue_multiplier() > 1.0 and ms.summary_line().contains("民单收益 +"), "授予商行总管后民单收益倍率生效")
	ms.set_chief_post("master_dyeing", "dyeing_chief", residents)
	for i in 4:
		ms.record_resident_work("scholar_0", "", "")
	check(int(ms.get_master("master_weaving").get("apprentice_progress", 0)) >= 100, "弟子随差事历练可臻传艺圆满")
	var events1: Array = ms.handle_era_transition(1, "弘治", residents)
	var successor: Dictionary = ms.get_master("master_weaving")
	check(events1.size() == 2 and String(successor.get("resident_id", "")) == "scholar_0" and int(successor.get("generation", 0)) == 2 and int(successor.get("skill_level", 0)) == 2 and String(successor.get("chief_post", "")) == "weaving_chief", "弘治换幕：有弟子名匠由弟子继任并保留匠首")
	check(String(ms.get_master("master_dyeing").get("chief_post", "")).is_empty() and int(ms.get_master("master_dyeing").get("skill_level", 0)) == 1 and ms.retired_masters.size() == 2, "弘治换幕：无弟子名匠荣休留札并辞去匠首")
	check(ms.handle_era_transition(1, "弘治", residents).is_empty() and ms.retired_masters.size() == 2, "同一时代换幕不重复结算名匠荣休")
	var events2: Array = ms.handle_era_transition(2, "万历", residents)
	check(events2.size() == 2 and ms.retired_masters.size() == 4 and String(ms.get_master("master_weaving").get("resident_id", "")) == "scholar_0", "万历换幕：其余名匠荣休而新继任者不再被重复结算")
	check(ms.resident_badge_text("scholar_0", residents).contains("织造匠首"), "继任弟子可显示名匠与匠首徽记文本")

	print("[CONTENT SELFTEST] SUMMARY · %d passed · %d failed" % [passed, 1 if failed else 0])
	quit(1 if failed else 0)
