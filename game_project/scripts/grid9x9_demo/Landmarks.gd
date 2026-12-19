extends RefCounted

# 常驻作用只看已竣工的名胜。造价、首建贺礼与仪式配色集中在这里。
const RETENTION := 0.60
const SALE_MULT := 1.25
const EXAM_PER_YEAR := 3
const MILL_OUTPUT := 4
const PAGODA := {
	"id": "pagoda", "cat": "landmark", "label": "大报恩寺琉璃塔", "width": 2,
	"cost": 240.0, "workers": 0, "phase": 1, "short": "2×2 · 出逃风险 −60%",
	"desc": "断粮时有 60% 概率挽留一名将出逃的工匠。每城限一座，首建获赠口粮 24 份。",
	"story": "九级浮屠映满江，檐铃声传遍织坊。匠户相约守望，善信送来一批口粮。",
	"food": 24, "color": Color("72e6ff"),
}
const GARDEN := {
	"id": "garden", "cat": "landmark", "label": "大观园", "width": 4,
	"cost": 560.0, "workers": 0, "phase": 1, "short": "4×4 · 民单银 +25%",
	"desc": "民间成衣交付时多得 25% 银两，可与名匠加成叠加。每城限一座，首建获贺银 80 两。",
	"story": "曲水绕亭，海棠初绽。绸商在园中设下试衣雅集，远道而来的客人争相订样。",
	"silver": 80, "color": Color("ff96bd"),
}
const TEMPLE := {
	"id": "temple", "cat": "landmark", "label": "孔庙", "width": 3,
	"cost": 420.0, "workers": 0, "phase": 1, "short": "3×3 · 每年考成 +3",
	"desc": "经营期间每逢岁末考成 +3，最高 100。每城限一座，首建获考成 +8、贺银 40 两。",
	"story": "杏坛弦歌再起，学子齐集泮池。织造局敬献祭服，礼部嘉许其兴学之功。",
	"exam": 8, "silver": 40, "color": Color("ffe28a"),
}
const CITY_GOD := {
	"id": "city_god", "cat": "landmark", "label": "城隍庙", "width": 3,
	"cost": 480.0, "workers": 0, "phase": 1, "short": "3×3 · 每轮多 1 粮",
	"desc": "全城磨坊口粮增产三分之一，2 份原粮可磨出 4 份口粮。每城限一座，首建获赠口粮 36 份。",
	"story": "锣鼓响过长街，乡民抬来新谷。各坊在庙前共立义仓，相约丰年储粮、荒年赈济。",
	"food": 36, "color": Color("ff7240"),
}
const IDS := ["pagoda", "garden", "temple", "city_god"]


static func celebrate(game, spec: Dictionary) -> void:
	var key := "landmark_" + String(spec.id)
	var title := "%s名胜建成" % spec.label
	var body := String(spec.story)
	if not game.triggered_events.has(key):
		game.triggered_events[key] = true
		var rewards := PackedStringArray()
		if spec.has("food"):
			game.grain += spec.food
			rewards.append("口粮 +%d 份" % spec.food)
		if spec.has("silver"):
			game.economy.post("名胜贺银", spec.silver)
			rewards.append("库银 +%d 两" % spec.silver)
		if spec.has("exam"):
			var gain := minf(spec.exam, 100.0 - game.court_exam)
			game.court_exam += gain
			rewards.append("考成 +%d" % gain if gain > 0 else "考成已满")
		body += "\n\n首建贺礼　" + "、".join(rewards)
	else:
		body = "名胜重光，百姓重聚。常驻作用已恢复，首建贺礼已领过。"
	body += "\n" + String(spec.desc).get_slice("。", 0) + "。"
	var meta := {"tier": "名胜落成", "subtitle": "%d 年 · 坊市同庆" % game._current_year(), "landmark": spec.id}
	game._record_history(title, body, meta)
	game._show_event_modal(title, body, [{"label": "同贺落成", "cb": func(): pass}], game.COL_GOLD, meta)
