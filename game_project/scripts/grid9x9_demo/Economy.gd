extends RefCounted

signal prioritized(job: Dictionary)
signal cancelled(job: Dictionary)

const Plan := preload("res://scripts/grid9x9_demo/BatchPlan.gd")
const BASE := {"grain":3,"cotton":2,"ramie":2,"silkworm":5,"raw_silk":6,"plant_dye":3,"gold_thread":4}
var game
var entries := {}
var previous := {}
var demand := {}
var supply := {}
var pressure := {}
var orders: Array[String] = []


func _init(host) -> void:
	game = host


func post(category: String, amount: float) -> void:
	game.silver += amount
	entries[category] = float(entries.get(category, 0)) + amount


func bought(items: Dictionary) -> void:
	for key in items:
		demand[key] = int(demand.get(key, 0)) + int(items[key])


func produced(key: String, qty: int = 1) -> void:
	supply[key] = int(supply.get(key, 0)) + qty


func price(key: String) -> int:
	var base := int(game.ERAS[game.era_index].grain_price) if key == "grain" else int(BASE[key])
	return maxi(1, base + roundi(float(pressure.get(key, 0)) * base))


func close_season() -> void:
	previous = entries
	entries = {}
	for key in BASE:
		var diff := float(demand.get(key, 0)) - float(supply.get(key, 0)) * 0.5
		pressure[key] = clampf(float(pressure.get(key, 0)) * 0.5 + diff * 0.07, -0.30, 0.50)
	demand.clear()
	supply.clear()


func revenue(job: Dictionary) -> int:
	var mult := 1.0
	if job.result.is_court:
		mult = game._exam_court_payout_mult()
		if game.unlocked_abilities.has("libu_praise"):
			mult += 0.20
	elif game.masters != null:
		mult *= float(game.masters.civilian_revenue_multiplier())
	return roundi(job.result.payout * mult)


func quote(result: Dictionary) -> Dictionary:
	var plan := Plan.quote(result, game.fabric_stock, game.inv)
	plan.result = result
	plan.cost = plan.fee + plan.dye_fee
	for key in plan.buy:
		plan.cost += int(plan.buy[key]) * price(key)
	# Compare the same pattern from scratch at today's replacement prices.
	var outside := Plan.quote(result, [], {})
	var full := int(outside.fee) + int(outside.dye_fee)
	for key in outside.buy:
		full += int(outside.buy[key]) * price(key)
	plan.full_cost = full
	plan.estimated = revenue(plan) - plan.cost
	plan.work = 0.0
	for stage in plan.stages:
		plan.work += stage.qty * stage.seconds
	plan.done = 0.0
	return plan


func limit(job: Dictionary) -> float:
	if not job.result.is_court:
		return float(job.get("order", job.result.order).remaining)
	var left := float(game.ERAS[game.era_index].duration) - float(game.era_elapsed)
	return left if job.result.is_fabric_order else minf(left, game.court_remaining)


# Event simulation. At each stage boundary the first eligible order in each
# workshop takes all its staffed machines, exactly as in _work_batch.
func forecast(extra: Dictionary = {}) -> Array:
	var jobs: Array = game.production_queue.duplicate()
	if not extra.is_empty():
		jobs.append(extra)
	var rates := {}
	var rows := []
	for job in jobs:
		var pure := 0.0
		var work := []
		for stage in job.stages:
			var shop: String = stage.shop
			if not rates.has(shop):
				rates[shop] = game._shop_rate(shop)
			var seconds := float(stage.qty * stage.seconds) - (float(job.elapsed) if work.is_empty() else 0.0)
			work.append({"shop":shop, "left":seconds})
			pure += seconds / rates[shop] if rates[shop] > 0 else INF
		rows.append({"work":work, "eta":INF, "pure":pure, "due":limit(job)})
	var clock := 0.0
	while true:
		var busy := {}
		var step := INF
		for row in rows:
			if row.work.is_empty():
				continue
			var task: Dictionary = row.work[0]
			if busy.has(task.shop) or rates[task.shop] <= 0:
				continue
			busy[task.shop] = row
			step = minf(step, task.left / rates[task.shop])
		if busy.is_empty():
			break
		clock += step
		for shop in busy:
			var row: Dictionary = busy[shop]
			var task: Dictionary = row.work[0]
			task.left -= step * rates[shop]
			if task.left <= 0.00001:
				row.work.pop_front()
				if row.work.is_empty():
					row.eta = clock
	return rows


func timing(row: Dictionary) -> String:
	if is_inf(row.eta):
		return "停工 · " + game._shop_name(row.work[0].shop) + "缺岗或未建"
	var slack := float(row.due) - float(row.eta)
	return "含排队约 %d 秒（等候 %d 秒） · %s %d 秒" % [
		ceili(row.eta), ceili(maxf(0, row.eta - row.pure)), "预计提前" if slack >= 0 else "预计延期", ceili(absf(slack))]


func record(job: Dictionary, amount: int, status: String) -> void:
	orders.push_front("第%d季  %s  ·  %s    预计 %+d 两    实际 %+d 两" % [
		game.season_count, job.order.title, status, job.estimated, amount - job.cost])
	if orders.size() > 50:
		orders.pop_back()


func prioritize(job: Dictionary) -> void:
	if not game.production_queue.has(job):
		return
	game.production_queue.erase(job)
	game.production_queue.push_front(job)
	prioritized.emit(job)


func returns_for(job: Dictionary) -> Dictionary:
	var ratio := 0.8 * clampf(1.0 - (job.done + job.elapsed) / job.work, 0.0, 1.0)
	var items: Dictionary = job.take.duplicate()
	for key in job.buy:
		items[key] = int(items.get(key, 0)) + int(job.buy[key])
	for key in items.keys():
		items[key] = floori(items[key] * ratio)
		if items[key] == 0:
			items.erase(key)
	return {"items":items, "cloth":floori(job.ready * ratio)}


func cancel(job: Dictionary) -> void:
	if not game.production_queue.has(job):
		return
	if bool(job.get("tutorial", false)):
		game.production_queue.erase(job)
		cancelled.emit(job)
		return
	var refund := returns_for(job)
	game.production_queue.erase(job)
	for key in refund.items:
		game.inv[key] += refund.items[key]
	if refund.cloth > 0:
		var sel: Dictionary = job.result.selection
		game._add_fabric_stock(sel.fabric_spec, refund.cloth, job.stock_quality, sel.fabric)
	var fine := 0
	if not job.result.is_court:
		game.civilian_orders.erase(job.order)
		fine = ceili(float(job.order.get("penalty_silver", 10)) * 0.5)
		post("解约赔付", -fine)
		game._refresh_civilian_orders()
	record(job, -fine, "撤单")
	cancelled.emit(job)


func grain_forecast() -> Dictionary:
	# Project at current staffing and speed. Carry fractional production
	# progress and raw grain forward instead of assuming a full first season.
	var farms := []
	for cell in game.occupied:
		var rec: Dictionary = game.occupied[cell]
		if rec.origin != cell or not rec.get("active",false) or rec.id not in ["grain_field","wheat_field","mill"]:
			continue
		farms.append({"mill":rec.id == "mill","progress":rec.progress,
			"rate":game._shop_speed(rec.id, game._has_water_bonus(cell)),
			"cycle":game.building_specs_by_id[rec.id].cycle})
	var raw := int(game.inv.raw_grain)
	var food := float(game.grain)
	var need := float(game._season_grain_need())
	var first := 0.0
	for season in range(1, 13):
		var dt := float(game.SEASON_SECONDS) - (float(game.season_timer) if season == 1 else 0.0)
		var mills := 0
		for farm in farms:
			farm.progress += farm.rate * dt
			var cycles := floori(farm.progress / farm.cycle)
			farm.progress -= cycles * farm.cycle
			if farm.mill:
				mills += cycles
			else:
				raw += cycles * 2
		var ground := mini(mills, floori(raw / 2.0))
		food += ground * 3
		raw -= ground * 2
		food -= need
		if season == 1:
			first = food
		if food < 0:
			return {"short":season,"first":first}
	return {"short":0,"first":first}
