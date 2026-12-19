extends RefCounted

# 每个时代保留独立账目，演示跳幕不重复领取奖励。
var founded := false
var reviews := 0
var support := 0
var thrift := 0
var careful_cut := true
var waste := 0
var sales := 0
var partner := false
var dues := 0
var wins := 0
var bid_sold := false
var audit_note := "尚未交单"
var ration_note := "尚未查粮"
var tax_note := "尚未征收"
var overlay: ColorRect
var title_label: Label
var report: Label
var detail_label: Label
var gold_button: Button
var cut_button: Button


func tick(d) -> void:
	match d.era_index:
		0:
			if not founded and d._has_workshop("farm") and d._has_workshop("loom") and d._has_workshop("embroidery_tailor") and d.warehouse.grain >= 2 and d.warehouse.cotton_cloth + d.warehouse.ramie_cloth >= 1:
				founded = true
				d.warehouse.grain -= 2
				d.artisans += 1
				d.silver += 24
				d._show_notice("三坊复工 · 拨粮安置匠户，新增 1 名匠人，获拨银 24 两。")
		1:
			while reviews < 4 and d.era_elapsed >= (reviews + 1) * 90:
				reviews += 1
				if d.warehouse.grain >= 2:
					d.warehouse.grain -= 2
					support += 1
					d.court_performance = minf(100, d.court_performance + 3)
					ration_note = "粮足，民心 +1，考成 +3"
					if support == 2:
						d.artisans += 1
						ration_note += "，乡民荐匠 +1"
				else:
					d.court_performance = maxf(0, d.court_performance - 4)
					ration_note = "缺粮，考成 −4"
				d._show_notice("节用考核 · " + ration_note)
		2:
			while dues < 3 and d.era_elapsed >= (dues + 1) * 120:
				dues += 1
				d.silver -= 30
				bid_sold = false
				tax_note = "第 %d 笔岁造支银 30 两" % dues
				if d.silver < 0:
					d.court_performance = maxf(0, d.court_performance - 6)
					tax_note += "，亏空扣考成 6"
				d._show_notice(tax_note)


func record_delivery(d, design: Dictionary, fabric: String, civilian: bool) -> void:
	if d.era_index != 1:
		return
	var quality := int(design.get("quality", d.quality_current))
	var gold := bool(design.get("gold_thread", false))
	var costly := fabric in ["brocade_robe_fabric", "gold_brocade_robe_fabric"] or (civilian and fabric == "robe_fabric")
	if gold or costly:
		waste += 1
		audit_note = "贵料第 %d 单，御史提醒" % waste
		if waste >= 2:
			d.court_performance = maxf(0, d.court_performance - 5)
			audit_note = "御史质疑铺张，考成 −5"
	elif design.get("pieces_used", 1) > 1:
		audit_note = "赶工多用一匹，未获节用奖"
	elif quality >= 75 and thrift < 3:
		thrift += 1
		d.court_performance = minf(100, d.court_performance + 4)
		audit_note = "节材优作，考成 +4"
	else:
		audit_note = "节用奖励已满" if thrift == 3 else "品质不足 75，未获节用奖"
	if civilian:
		sales += 1
		if sales == 2:
			audit_note += "，商人邀约已到"


func summary(d) -> String:
	match d.era_index:
		0:
			return "礼制重建 · " + ("三坊已复工" if founded else "三坊复工领拨银")
		1:
			return "节用考核 · 民心 %d  商单 %d" % [support, sales]
		_:
			return "奢华与财政 · 岁造 %d/3  竞售 %d" % [dues, wins]


func details(d) -> String:
	var stock: Dictionary = d.warehouse
	match d.era_index:
		0:
			return ("三坊复工已获拨银 24 两和匠人 1 名。" if founded else "建农圃、织机坊和裁绣坊，备一匹棉布或麻布。自动拨粮 2 份，招匠 1 名，获银 24 两。") + "\n点击已建农圃轮换作物。四合院可添两名匠人。\n先试制道袍，再交文官补服。可售余布筹建新坊，也可留布做民单。"
		1:
			return "每 90 秒拨粮 2 份，供足两次添匠 1 名。下次查粮 %d 秒后。\n查粮 %d/4 · %s\n水车两格内练丝或染布可提高品质。品质 ≥75，民单用棉麻或彩布、官单用普通袍料，不加金线，每单考成 +4，限三单。\n民单用丝袍料、任意单用锦缎或加金线均记贵料。第二单起每单考成 −5。加金线民单加价 16 两。\n民单可切换套裁（用 1 匹，工时正常）或赶工（用 2 匹，工时减半，不获节用奖）。\n节材 %d/3 · 贵料 %d 单 · %s\n交付两笔民单并建绸缎市集可签约，后续民单加价三成，购金每轴 9 两（未签约 12 两）。" % [ceili((reviews + 1) * 90 - d.era_elapsed), reviews, ration_note, thrift, waste, audit_note]
		_:
			var due := "本朝岁造已缴清" if dues == 3 else "下笔岁造还有 %d 秒" % ceili((dues + 1) * 120 - d.era_elapsed)
			return "每 120 秒征银 30 两，共三笔，亏空扣考成 6。%s。\n%s。弘治民心 %d，节材 %d 单，贵料 %d 单。\n花楼以生丝 2、染料 1 织锦，有金线时优先织金。御用朝服须留织金袍料、官补和金线各 1。\n本轮商行出价 %d 两，品质须达 %d。每轮限售一匹织金锦，缴岁造后换一轮。\n品质 %d · 织金锦 %d · 妆花锦 %d · %s" % [due, tax_note, support, thrift, waste, 36 + dues * 8, 75 + dues * 5, d.quality_current, stock.gold_brocade_robe_fabric, stock.brocade_robe_fabric, "已成交" if bid_sold else "待竞售"]


func open(d) -> void:
	if is_instance_valid(overlay):
		return
	overlay = ColorRect.new()
	overlay.color = Color(0.04, 0.07, 0.06, 0.78)
	d.ui_layer.add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	overlay.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var card: PanelContainer = d._panel(center, Color("202f29"), Color("d9b46d"))
	var box := VBoxContainer.new()
	card.add_child(box)
	box.custom_minimum_size.x = 590
	box.add_theme_constant_override("separation", 10)
	title_label = d._label(box, summary(d), 22, Color("f3d78c"))
	detail_label = d._label(box, details(d), 16)
	report = d._label(box, "", 15, Color("f3d78c"))
	refresh(d, "查账时停表")
	d._button(box, "购粮 2 份 · 4 两", trade.bind(d, "grain"))
	d._button(box, "出售棉麻布 1 匹 · 4 两", trade.bind(d, "cloth"))
	if d.era_index > 0:
		d._button(box, "采买生丝 3 份、染料 3 份 · 18 两", trade.bind(d, "silk"))
		gold_button = d._button(box, "购金线 1 轴 · %d 两" % (9 if partner else 12), trade.bind(d, "gold"))
		if d.era_index == 1:
			cut_button = d._button(box, "", _toggle_cut)
			_cut_label()
		if not partner and d.era_index == 1:
			d._button(box, "与绸缎商行签约", trade.bind(d, "partner"))
		if d.era_index == 2:
			d._button(box, "竞售织金锦", trade.bind(d, "bid"))
			d._button(box, "出售妆花锦 1 匹 · 18 两", trade.bind(d, "brocade"))
	d._button(box, "合上账簿", overlay.queue_free)


func _toggle_cut() -> void:
	careful_cut = not careful_cut
	_cut_label()


func _cut_label() -> void:
	if is_instance_valid(cut_button):
		cut_button.text = "棉麻彩布民单 · 套裁 1 匹，工时正常  |  切换赶工" if careful_cut else "棉麻彩布民单 · 赶工 2 匹，工时减半  |  切换套裁"


func refresh(d, message: String) -> void:
	if is_instance_valid(title_label):
		title_label.text = summary(d)
	if is_instance_valid(detail_label):
		detail_label.text = details(d)
	if is_instance_valid(gold_button):
		gold_button.text = "购金线 1 轴 · %d 两" % (9 if partner else 12)
	if is_instance_valid(report):
		report.text = "库银 %.1f 两 · 粮 %d · 棉麻布 %d · 金线 %d\n%s" % [d.silver, d.warehouse.grain, d.warehouse.cotton_cloth + d.warehouse.ramie_cloth, d.warehouse.gold_thread, message]
	d._update_hud()


func trade(d, action: String) -> void:
	var stock: Dictionary = d.warehouse
	var message := "库存不足"
	match action:
		"silk":
			message = "库银不足"
			if d.silver >= 18:
				d.silver -= 18
				stock.raw_silk += 3
				stock.plant_dye += 3
				message = "生丝、染料各入库 3 份"
		"grain", "gold":
			var cost := 4 if action == "grain" else (9 if partner else 12)
			message = "库银不足"
			if d.silver >= cost:
				d.silver -= cost
				if action == "grain":
					stock.grain += 2
				else:
					stock.gold_thread += 1
				message = "采买入库，支银 %d 两" % cost
		"cloth", "brocade":
			var item := "brocade_robe_fabric" if action == "brocade" else ("cotton_cloth" if stock.cotton_cloth > 0 else "ramie_cloth")
			if stock[item] > 0:
				stock[item] -= 1
				var price := 18 if action == "brocade" else 4
				d.silver += price
				message = "售出一匹，入账 %d 两" % price
		"partner":
			message = "须交两笔弘治民单（或有前朝商行人情）并建绸缎市集"
			if (sales >= 2 or d.chronicle.has_flag("partner_credit")) and d._has_workshop("silk_market"):
				partner = true
				message = "已签约，优惠延续至万历"
		"bid":
			message = "需一匹织金锦且品质达到本轮门槛"
			if bid_sold:
				message = "本轮已成交"
			elif stock.gold_brocade_robe_fabric > 0 and d.quality_current >= 75 + dues * 5:
				stock.gold_brocade_robe_fabric -= 1
				d.silver += 36 + dues * 8
				wins += 1
				bid_sold = true
				message = "竞售得银 %d 两" % (36 + dues * 8)
	refresh(d, message)
