extends Node
## Central single-player economy, progression and save service.
signal state_changed
signal notification_requested(message: String)

const SAVE_PATH := "user://business_empire_save.json"
const BACKUP_PATH := "user://business_empire_save.backup.json"
const OFFLINE_CAP_SECONDS := 8.0 * 60.0 * 60.0
const EUR_RATE := 0.92
const SAVE_INTERVAL := 10.0

var cash_cents: int = 1000000
var eur_cents: int = 0
var selected_currency: String = "USD"
var language: String = "ar"
var player_level: int = 1
var lifetime_earnings_cents: int = 0
var total_businesses_bought: int = 0
var total_upgrades: int = 0
var prestige_points: int = 0
var last_timestamp: int = 0
var save_accumulator: float = 0.0
var ui_accumulator: float = 0.0
var income_fractional: float = 0.0
var offline_earnings_last_load: int = 0

var districts: Dictionary = {
	"commercial": {"name": "Commercial", "unlocked": true, "cost": 0, "business_ids": ["corner_store", "fashion_shop"]},
	"restaurants": {"name": "Restaurants", "unlocked": false, "cost": 2500000, "business_ids": ["coffee_house", "restaurant"]},
	"industrial": {"name": "Industrial", "unlocked": false, "cost": 12000000, "business_ids": ["factory"]},
	"logistics": {"name": "Logistics", "unlocked": false, "cost": 65000000, "business_ids": ["delivery_company"]},
	"real_estate": {"name": "Real Estate", "unlocked": false, "cost": 250000000, "business_ids": ["hotel"]},
	"technology": {"name": "Technology", "unlocked": false, "cost": 1200000000, "business_ids": ["software_company"]},
	"financial": {"name": "Financial", "unlocked": false, "cost": 6000000000, "business_ids": ["investment_firm"]}
}

var businesses: Dictionary = {
	"corner_store": {"name":"Corner Store","district":"commercial","cost":0,"revenue":18000,"expense":4500,"level":1,"owned":true,"employees":1,"manager":false,"description":"A neighborhood convenience store."},
	"fashion_shop": {"name":"Fashion Boutique","district":"commercial","cost":180000,"revenue":42000,"expense":13000,"level":1,"owned":false,"employees":0,"manager":false,"description":"A premium clothing retailer."},
	"coffee_house": {"name":"Coffee House","district":"restaurants","cost":550000,"revenue":78000,"expense":28000,"level":1,"owned":false,"employees":0,"manager":false,"description":"A busy specialty coffee shop."},
	"restaurant": {"name":"City Restaurant","district":"restaurants","cost":1100000,"revenue":145000,"expense":62000,"level":1,"owned":false,"employees":0,"manager":false,"description":"A full-service restaurant."},
	"factory": {"name":"Manufacturing Plant","district":"industrial","cost":4200000,"revenue":520000,"expense":245000,"level":1,"owned":false,"employees":0,"manager":false,"description":"A scalable manufacturing operation."},
	"delivery_company": {"name":"Delivery Company","district":"logistics","cost":18000000,"revenue":1900000,"expense":900000,"level":1,"owned":false,"employees":0,"manager":false,"description":"Regional transport and delivery."},
	"hotel": {"name":"Grand Hotel","district":"real_estate","cost":75000000,"revenue":7200000,"expense":3600000,"level":1,"owned":false,"employees":0,"manager":false,"description":"A premium hospitality asset."},
	"software_company": {"name":"Software Studio","district":"technology","cost":360000000,"revenue":28000000,"expense":11500000,"level":1,"owned":false,"employees":0,"manager":false,"description":"A growing technology company."},
	"investment_firm": {"name":"Investment Firm","district":"financial","cost":1800000000,"revenue":125000000,"expense":52000000,"level":1,"owned":false,"employees":0,"manager":false,"description":"A diversified financial group."}
}

var employee_roles: Dictionary = {
	"worker": {"name":"Worker","hire_cost":25000,"salary":2200,"revenue_bonus":0.04},
	"sales": {"name":"Sales Specialist","hire_cost":55000,"salary":4200,"revenue_bonus":0.08},
	"accountant": {"name":"Accountant","hire_cost":80000,"salary":5000,"revenue_bonus":0.0,"expense_reduction":0.08},
	"manager": {"name":"Manager","hire_cost":180000,"salary":12000,"revenue_bonus":0.12}
}

var employees_by_business: Dictionary = {}
var investments: Dictionary = {
	"bluechip": {"name":"Bluechip Holdings","price":50000,"shares":0,"dividend_rate":0.0015},
	"greenenergy": {"name":"Green Energy Co.","price":125000,"shares":0,"dividend_rate":0.0022},
	"techindex": {"name":"Technology Index","price":300000,"shares":0,"dividend_rate":0.0028}
}
var missions: Dictionary = {
	"first_purchase": {"title":"First acquisition","description":"Own your first business.","reward":50000,"completed":false},
	"three_upgrades": {"title":"Continuous improvement","description":"Purchase three upgrades.","reward":125000,"completed":false},
	"five_employees": {"title":"Build a team","description":"Hire five employees.","reward":200000,"completed":false},
	"millionaire": {"title":"Millionaire","description":"Reach $1,000,000 cash.","reward":350000,"completed":false},
	"five_businesses": {"title":"Business empire","description":"Own five different businesses.","reward":750000,"completed":false},
	"district_pioneer": {"title":"District pioneer","description":"Unlock three city districts.","reward":500000,"completed":false},
	"major_investor": {"title":"Major investor","description":"Own five investment shares.","reward":400000,"completed":false}
}
var mission_claimed: Dictionary = {}
var mission_ready_notified: Dictionary = {}
var _offline_elapsed: int = 0

func _ready() -> void:
	load_game()

func _process(delta: float) -> void:
	var profit_per_second := float(get_total_profit_per_minute()) / 60.0
	if not is_zero_approx(profit_per_second):
		income_fractional += profit_per_second * delta
		var earned := int(floor(income_fractional)) if income_fractional >= 0.0 else int(ceil(income_fractional))
		if earned != 0:
			income_fractional -= float(earned)
			cash_cents = maxi(0, cash_cents + earned)
			if earned > 0:
				lifetime_earnings_cents += earned
	ui_accumulator += delta
	if ui_accumulator >= 1.0:
		ui_accumulator = 0.0
		_check_missions()
		state_changed.emit()
	save_accumulator += delta
	if save_accumulator >= SAVE_INTERVAL:
		save_accumulator = 0.0
		save_game()

func get_total_profit_per_minute() -> int:
	var total := get_total_revenue_per_minute() - get_total_expenses_per_minute()
	for investment_id in investments:
		var investment: Dictionary = investments[investment_id]
		total += int(float(investment.price) * int(investment.shares) * float(investment.dividend_rate))
	return total

func get_business_profit_per_minute(business_id: String) -> int:
	return get_business_revenue_per_minute(business_id) - get_business_expenses_per_minute(business_id)

func get_business_revenue_per_minute(business_id: String) -> int:
	if not businesses.has(business_id):
		return 0
	var business: Dictionary = businesses[business_id]
	if not business.owned:
		return 0
	var bonus := 0.12 if business.manager else 0.0
	for role_id in employees_by_business.get(business_id, []):
		var role: Dictionary = employee_roles.get(role_id, {})
		bonus += float(role.get("revenue_bonus", 0.0))
	return int(float(business.revenue) * int(business.level) * (1.0 + bonus))

func get_business_expenses_per_minute(business_id: String) -> int:
	if not businesses.has(business_id):
		return 0
	var business: Dictionary = businesses[business_id]
	if not business.owned:
		return 0
	var reduction := 0.0
	var salaries := int(employee_roles.get("manager", {}).get("salary", 0)) if bool(business.manager) else 0
	for role_id in employees_by_business.get(business_id, []):
		var role: Dictionary = employee_roles.get(role_id, {})
		reduction += float(role.get("expense_reduction", 0.0))
		salaries += int(role.get("salary", 0))
	return int(float(int(business.expense) * int(business.level)) * (1.0 - minf(reduction, 0.4))) + salaries

func get_total_revenue_per_minute() -> int:
	var total := 0
	for business_id in businesses:
		total += get_business_revenue_per_minute(str(business_id))
	return total

func get_total_expenses_per_minute() -> int:
	var total := 0
	for business_id in businesses:
		total += get_business_expenses_per_minute(str(business_id))
	return total

func get_owned_business_count() -> int:
	var total := 0
	for business_id in businesses:
		if businesses[business_id].owned:
			total += 1
	return total

func get_employee_count() -> int:
	var total := 0
	for business_id in employees_by_business:
		total += employees_by_business[business_id].size()
	return total

func purchase_business(business_id: String) -> bool:
	if not businesses.has(business_id):
		return false
	var b: Dictionary = businesses[business_id]
	if b.owned or not is_district_unlocked(str(b.district)) or cash_cents < int(b.cost):
		return false
	cash_cents -= int(b.cost)
	b.owned = true
	businesses[business_id] = b
	total_businesses_bought += 1
	_check_missions()
	_commit_change("Acquired " + str(b.name))
	return true

func upgrade_business(business_id: String) -> bool:
	if not businesses.has(business_id):
		return false
	var b: Dictionary = businesses[business_id]
	if not b.owned:
		return false
	var price := get_upgrade_cost(business_id)
	if cash_cents < price:
		return false
	cash_cents -= price
	b.level = int(b.level) + 1
	businesses[business_id] = b
	total_upgrades += 1
	player_level = maxi(player_level, 1 + int(total_upgrades / 3))
	_check_missions()
	_commit_change("Upgraded " + str(b.name))
	return true

func get_upgrade_cost(business_id: String) -> int:
	if not businesses.has(business_id):
		return 0
	var b: Dictionary = businesses[business_id]
	return int(float(b.cost if int(b.cost) > 0 else 50000) * (0.65 + float(b.level) * 0.48))

func hire_employee(business_id: String, role_id: String) -> bool:
	if not businesses.has(business_id) or not employee_roles.has(role_id):
		return false
	var b: Dictionary = businesses[business_id]
	var role: Dictionary = employee_roles[role_id]
	if not b.owned or cash_cents < int(role.hire_cost):
		return false
	cash_cents -= int(role.hire_cost)
	var list: Array = employees_by_business.get(business_id, [])
	list.append(role_id)
	employees_by_business[business_id] = list
	b.employees = list.size()
	businesses[business_id] = b
	_check_missions()
	_commit_change("Hired " + str(role.name))
	return true

func hire_manager(business_id: String) -> bool:
	if not businesses.has(business_id):
		return false
	var b: Dictionary = businesses[business_id]
	if not b.owned or b.manager or cash_cents < 180000:
		return false
	cash_cents -= 180000
	b.manager = true
	businesses[business_id] = b
	_commit_change("Manager appointed")
	return true

func fire_employee(business_id: String, employee_index: int) -> bool:
	if not businesses.has(business_id) or not bool(businesses[business_id].owned):
		return false
	var list: Array = employees_by_business.get(business_id, [])
	if employee_index < 0 or employee_index >= list.size():
		return false
	list.remove_at(employee_index)
	employees_by_business[business_id] = list
	var business: Dictionary = businesses[business_id]
	business.employees = list.size()
	businesses[business_id] = business
	_commit_change("Employee dismissed")
	return true

func fire_manager(business_id: String) -> bool:
	if not businesses.has(business_id):
		return false
	var business: Dictionary = businesses[business_id]
	if not bool(business.owned) or not bool(business.manager):
		return false
	business.manager = false
	businesses[business_id] = business
	_commit_change("Manager dismissed")
	return true

func unlock_district(district_id: String) -> bool:
	if not districts.has(district_id):
		return false
	var d: Dictionary = districts[district_id]
	if d.unlocked or cash_cents < int(d.cost):
		return false
	d.unlocked = true
	districts[district_id] = d
	_commit_change("Unlocked " + str(d.name))
	return true

func is_district_unlocked(district_id: String) -> bool:
	return districts.has(district_id) and bool(districts[district_id].unlocked)

func buy_investment(investment_id: String, shares: int = 1) -> bool:
	if not investments.has(investment_id) or shares <= 0:
		return false
	var item: Dictionary = investments[investment_id]
	var cost := int(item.price) * shares
	if cash_cents < cost:
		return false
	cash_cents -= cost
	item.shares = int(item.shares) + shares
	investments[investment_id] = item
	_commit_change("Investment purchased")
	return true

func claim_mission(mission_id: String) -> bool:
	if not missions.has(mission_id):
		return false
	var mission: Dictionary = missions[mission_id]
	if mission.completed or not _mission_condition(mission_id):
		return false
	mission.completed = true
	missions[mission_id] = mission
	cash_cents += int(mission.reward)
	mission_claimed[mission_id] = true
	mission_ready_notified.erase(mission_id)
	_commit_change("Mission reward claimed")
	return true

func _mission_condition(mission_id: String) -> bool:
	match mission_id:
		"first_purchase": return total_businesses_bought >= 1
		"three_upgrades": return total_upgrades >= 3
		"five_employees": return get_employee_count() >= 5
		"millionaire": return cash_cents >= 100000000
		"five_businesses": return get_owned_business_count() >= 5
		"district_pioneer":
			var unlocked_count := 0
			for district_id in districts:
				if districts[district_id].unlocked:
					unlocked_count += 1
			return unlocked_count >= 3
		"major_investor":
			var total_shares := 0
			for investment_id in investments:
				total_shares += int(investments[investment_id].shares)
			return total_shares >= 5
	return false

func _check_missions() -> void:
	for mission_id in missions:
		var mission: Dictionary = missions[mission_id]
		if not bool(mission.get("completed", false)) and _mission_condition(str(mission_id)) and not bool(mission_ready_notified.get(mission_id, false)):
			mission_ready_notified[mission_id] = true
			notification_requested.emit("Mission ready: " + str(mission.title))

func format_money(cents: int, currency: String = "") -> String:
	var code := selected_currency if currency.is_empty() else currency
	var amount := float(cents) / 100.0
	if code == "EUR":
		amount *= EUR_RATE
	return ("€" if code == "EUR" else "$") + _compact_number(amount)

func _compact_number(value: float) -> String:
	if absf(value) >= 1000000000.0:
		return "%.2fB" % (value / 1000000000.0)
	if absf(value) >= 1000000.0:
		return "%.2fM" % (value / 1000000.0)
	if absf(value) >= 1000.0:
		return "%.1fK" % (value / 1000.0)
	return "%.2f" % value

func set_currency(code: String) -> void:
	if code in ["USD", "EUR"]:
		selected_currency = code
		state_changed.emit()

func set_language(code: String) -> void:
	if code in ["ar", "en"] and language != code:
		language = code
		save_game()
		state_changed.emit()

func save_game() -> void:
	last_timestamp = int(Time.get_unix_time_from_system())
	var data := {
		"save_version": 1,
		"cash_cents": cash_cents,
		"eur_cents": eur_cents,
		"selected_currency": selected_currency,
		"language": language,
		"player_level": player_level,
		"lifetime_earnings_cents": lifetime_earnings_cents,
		"total_businesses_bought": total_businesses_bought,
		"total_upgrades": total_upgrades,
		"prestige_points": prestige_points,
		"last_timestamp": last_timestamp,
		"businesses": businesses,
		"districts": districts,
		"employees_by_business": employees_by_business,
		"investments": investments,
		"missions": missions
	}
	var json_text := JSON.stringify(data)
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_error("Unable to write save file: " + str(FileAccess.get_open_error()))
		return
	file.store_string(json_text)
	file.close()
	var backup := FileAccess.open(BACKUP_PATH, FileAccess.WRITE)
	if backup != null:
		backup.store_string(json_text)
		backup.close()

func load_game() -> void:
	var data: Dictionary = {}
	if FileAccess.file_exists(SAVE_PATH):
		data = _read_save(SAVE_PATH)
	if data.is_empty() and FileAccess.file_exists(BACKUP_PATH):
		data = _read_save(BACKUP_PATH)
	if not data.is_empty():
		_apply_save(data)
		var previous_time := int(data.get("last_timestamp", Time.get_unix_time_from_system()))
		var elapsed := clampi(int(Time.get_unix_time_from_system()) - previous_time, 0, int(OFFLINE_CAP_SECONDS))
		_offline_elapsed = elapsed
		offline_earnings_last_load = maxi(0, int(float(get_total_profit_per_minute()) * float(elapsed) / 60.0))
		cash_cents += offline_earnings_last_load
		lifetime_earnings_cents += offline_earnings_last_load
		if offline_earnings_last_load > 0:
			notification_requested.emit("Offline earnings: " + format_money(offline_earnings_last_load))
	else:
		last_timestamp = int(Time.get_unix_time_from_system())
	state_changed.emit()

func _read_save(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	return parsed if parsed is Dictionary else {}

func _apply_save(data: Dictionary) -> void:
	cash_cents = int(data.get("cash_cents", cash_cents))
	eur_cents = int(data.get("eur_cents", 0))
	selected_currency = str(data.get("selected_currency", "USD"))
	language = str(data.get("language", "ar"))
	if language not in ["ar", "en"]:
		language = "ar"
	player_level = int(data.get("player_level", 1))
	lifetime_earnings_cents = int(data.get("lifetime_earnings_cents", 0))
	total_businesses_bought = int(data.get("total_businesses_bought", 0))
	total_upgrades = int(data.get("total_upgrades", 0))
	prestige_points = int(data.get("prestige_points", 0))
	if data.get("businesses") is Dictionary:
		businesses = _merge_saved_dictionary(businesses, data.businesses)
	if data.get("districts") is Dictionary:
		districts = _merge_saved_dictionary(districts, data.districts)
	if data.get("employees_by_business") is Dictionary:
		employees_by_business = data.employees_by_business.duplicate(true)
	if data.get("investments") is Dictionary:
		investments = _merge_saved_dictionary(investments, data.investments)
	if data.get("missions") is Dictionary:
		missions = _merge_saved_dictionary(missions, data.missions)
	mission_ready_notified.clear()

func _merge_saved_dictionary(defaults: Dictionary, saved: Dictionary) -> Dictionary:
	var merged := defaults.duplicate(true)
	for key in saved:
		if merged.has(key) and merged[key] is Dictionary and saved[key] is Dictionary:
			var item: Dictionary = merged[key].duplicate(true)
			for field in saved[key]:
				item[field] = saved[key][field]
			merged[key] = item
		else:
			merged[key] = saved[key]
	return merged

func reset_for_tests() -> void:
	mission_ready_notified.clear()
	mission_claimed.clear()
	cash_cents = 1000000
	eur_cents = 0
	selected_currency = "USD"
	player_level = 1
	lifetime_earnings_cents = 0
	total_upgrades = 0
	total_businesses_bought = 0
	prestige_points = 0
	income_fractional = 0.0
	employees_by_business.clear()
	for id in businesses:
		businesses[id].owned = (id == "corner_store")
		businesses[id].level = 1
		businesses[id].employees = 1 if id == "corner_store" else 0
		businesses[id].manager = false
	for id in districts:
		districts[id].unlocked = (id == "commercial")
	for id in investments:
		investments[id].shares = 0
	for id in missions:
		missions[id].completed = false

func _commit_change(message: String) -> void:
	notification_requested.emit(message)
	save_game()
	state_changed.emit()
