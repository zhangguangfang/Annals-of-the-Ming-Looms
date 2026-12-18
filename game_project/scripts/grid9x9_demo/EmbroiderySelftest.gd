extends SceneTree

const DESK := preload("res://scripts/grid9x9_demo/GarmentDeskModal.gd")
const SOURCE := preload("res://scripts/grid9x9_demo/Grid9x9Demo.gd")
const STOCK := {"plain_cloth":5,"colored_cloth":5,"robe_fabric":5,"gold_brocade":5,"badge":5,"gold_thread":5,"gold_badge":5}
var failed := false

func _initialize() -> void:
	call_deferred("_test")

func _check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		printerr("[FAIL] ",message)

func _test() -> void:
	var desk := DESK.new()
	root.add_child(desk)
	var issued := []
	desk.submitted.connect(func(r): issued.append(r))
	desk.open_for_order(SOURCE.CIVILIAN_TEMPLATES[0],STOCK,80,0)
	desk._fabric_preview_box.pressed.emit()
	for fabric in [[0,0],[1,0],[2,2],[2,1],[2,0]]:
		desk._choose("material",fabric[0])
		desk._choose("weave",fabric[1])
		_check(desk._cloth_sheet.visible,"换料时保留展样")
		for mat in [desk._cloth_mat,desk._garment_mat,desk._bolt_mat]:
			_check(mat.get_shader_parameter("silk") == float(fabric[0] == 2),"丝光同步")
			_check(mat.get_shader_parameter("ramie") == float(fabric[0] == 1),"麻纱同步")
			_check((mat.get_shader_parameter("openwork_strength") > 0) == (fabric[1] == 1),"罗眼同步")
	var price := float(desk._evaluate()["payout"])
	desk._set_cloth_light(0.85)
	_check(desk._cloth_mat.get_shader_parameter("light_x") == desk._garment_mat.get_shader_parameter("light_x"),"布样与成衣光位一致")
	_check(float(desk._evaluate()["payout"]) == price,"移光不影响售价")
	desk._switch_page(1)
	_check(not desk._cloth_sheet.visible,"切换版型页收起布样")
	desk._open_cloth()
	desk.open_for_order(SOURCE.ERAS[0]["court_order"],STOCK,85,0)
	_check(not desk._cloth_sheet.visible,"跨单收起布样")
	desk._switch_page(4)
	_check(desk._hoop.visible,"预选补子可预览")
	var art := {}
	for i in range(1,desk._badge_btns.size()):
		desk._badge_btns[i].pressed.emit()
		var tex := desk._badge_rect.texture
		_check(tex != null and tex == desk._hoop._art.texture and tex == desk._badge_btns[i].icon,"图样一致 %d" % i)
		art[tex] = true
	_check(art.size() == 5,"五个独立纹样")
	desk._badge_btns[0].pressed.emit()
	_check(not desk._hoop.visible,"移除补子即停止刺绣")
	desk._badge_btns[1].pressed.emit()
	desk._switch_page(0)
	_check(not desk._hoop.visible,"切页收绷")
	desk._switch_page(4)
	desk._on_submit_pressed()
	desk._on_submit_pressed()
	_check(not desk._hoop.visible and desk._receipt.visible and issued.size() == 1,"刺绣中交付只入账一次")
	desk.open_for_order(SOURCE.ERAS[0]["court_fabric_order"],STOCK,85,0)
	desk.apply_fabric_spec(SOURCE.ERAS[0]["court_fabric_order"]["req_fabric_spec"])
	desk._switch_page(4)
	_check(not desk._hoop.visible and not desk._receipt.visible,"匹料不显示刺绣")
	desk._fabric_preview_box.pressed.emit()
	_check(desk._cloth_sheet.visible,"官造匹卷可展开布样")
	desk._on_submit_pressed()
	_check(not desk._cloth_sheet.visible,"交付即收样")
	_check(desk._receipt.visible and desk._letter_amount.text.contains("验布"),"验布回执")
	for order in SOURCE.CIVILIAN_TEMPLATES:
		_check(DESK.CustomerLetter.VOICES.has(order.title.get_slice("·",0).strip_edges()),order.title+" 专属口吻")
		desk.open_for_order(order,STOCK,80,order["era_min"])
		var before := issued.size()
		var ev := desk._evaluate()
		desk._on_submit_pressed()
		_check(issued.size() == before+1 and not desk._letter_quote.text.is_empty(),order.title)
		_check(desk._letter_amount.text == "成交  %d 两" % roundi(ev["payout"]),order.title+" 回笺价")
		var first := desk._letter_quote.text
		if ev["matches"].values().has(false):
			continue
		desk.open_for_order(order,STOCK,80,order["era_min"])
		desk._choose("main",1 if ev["sel"]["dye"] != "crimson" else 2)
		desk._on_submit_pressed()
		_check(desk._letter_quote.text != first,order.title+" 换色评语")
	var dissent := DESK.CustomerLetter.compose({}, {}, {}, [
		{"label":"商贾","verdict":"抢手高价"}, {"label":"农夫","verdict":"丝贵压价"}
	])
	_check(dissent.contains("商贾") and dissent.contains("农夫") and dissent.contains("太贵"),"合单回笺反映不同客群出价")
	desk.free()
	if not failed:
		print("[PASS] 织物展样与移光、补子切换、跨单、验布与 %d 封顾客回笺" % SOURCE.CIVILIAN_TEMPLATES.size())
	quit(1 if failed else 0)
