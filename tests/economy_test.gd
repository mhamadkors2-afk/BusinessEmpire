extends SceneTree

var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _assert_true(condition: bool, label: String) -> void:
	if condition:
		print("PASS: " + label)
	else:
		push_error("FAIL: " + label)
		failures += 1

func _run() -> void:
	var script := load("res://scripts/game_state.gd") as Script
	var state := script.new() as Node
	root.add_child(state)
	state.reset_for_tests()

	_assert_true(not state._mission_condition("first_purchase"), "first purchase mission is locked before the first acquisition")
	_assert_true(not state.claim_mission("first_purchase"), "unearned mission rewards cannot be claimed")
	var starting_cash: int = state.cash_cents
	_assert_true(state.purchase_business("fashion_shop"), "purchase affordable business")
	_assert_true(state._mission_condition("first_purchase"), "first purchase mission unlocks after acquiring a business")
	_assert_true(state.cash_cents < starting_cash, "purchase deducts cash")
	_assert_true(not state.purchase_business("fashion_shop"), "cannot purchase same business twice")

	var owned_cash: int = state.cash_cents
	_assert_true(state.upgrade_business("corner_store"), "upgrade owned business")
	_assert_true(state.cash_cents < owned_cash, "upgrade deducts cash")

	_assert_true(state.hire_employee("corner_store", "worker"), "hire worker")
	_assert_true(state.get_employee_count() == 1, "employee count updates")
	_assert_true(state.hire_manager("corner_store"), "appoint manager")
	var payroll_before_dismissal: int = state.get_business_expenses_per_minute("corner_store")
	_assert_true(state.fire_employee("corner_store", 0), "dismiss existing employee")
	_assert_true(state.get_employee_count() == 0, "dismissal updates staff roster count")
	_assert_true(state.get_business_expenses_per_minute("corner_store") < payroll_before_dismissal, "dismissal removes recurring salary cost")
	_assert_true(not state.fire_employee("corner_store", 0), "cannot dismiss an employee outside the roster")
	var manager_payroll: int = state.get_business_expenses_per_minute("corner_store")
	_assert_true(state.fire_manager("corner_store"), "dismiss appointed manager")
	_assert_true(state.get_business_expenses_per_minute("corner_store") < manager_payroll, "manager dismissal removes recurring salary")
	_assert_true(not state.fire_manager("corner_store"), "cannot dismiss a manager twice")
	_assert_true(
		state.get_business_profit_per_minute("corner_store") == state.get_business_revenue_per_minute("corner_store") - state.get_business_expenses_per_minute("corner_store"),
		"individual business profit reconciles with revenue and expenses"
	)

	_assert_true(not state.unlock_district("restaurants") or state.districts.restaurants.unlocked, "district unlock logic")
	state.cash_cents = 1000000000
	_assert_true(state.unlock_district("restaurants"), "unlock district with sufficient funds")
	_assert_true(state.is_district_unlocked("restaurants"), "district state persists in memory")

	_assert_true(state.buy_investment("bluechip", 2), "purchase investment shares")
	_assert_true(int(state.investments.bluechip.shares) == 2, "investment share count updates")
	_assert_true(state.get_total_profit_per_minute() > 0, "portfolio generates net income")
	var dividend_total := 0
	for investment_id in state.investments:
		var investment: Dictionary = state.investments[investment_id]
		dividend_total += int(float(investment.price) * int(investment.shares) * float(investment.dividend_rate))
	_assert_true(
		state.get_total_profit_per_minute() == state.get_total_revenue_per_minute() - state.get_total_expenses_per_minute() + dividend_total,
		"dashboard revenue, operating expenses and dividends reconcile"
	)
	_assert_true(state.get_total_expenses_per_minute() > 0, "operating expenses are calculated independently of dividends")
	_assert_true(state.format_money(123456, "USD").begins_with("$"), "USD formatting")
	_assert_true(state.format_money(123456, "EUR").begins_with("€"), "EUR formatting")

	var migrated_missions: Dictionary = state._merge_saved_dictionary(state.missions, {
		"first_purchase": {"completed": true}
	})
	_assert_true(migrated_missions.has("five_businesses"), "older saves retain newly added missions")
	_assert_true(bool(migrated_missions.first_purchase.completed), "saved mission progress is preserved")

	var notifications: Array[String] = []
	state.notification_requested.connect(func(message: String) -> void:
		notifications.append(message)
	)
	state.cash_cents = 100000000
	state._check_missions()
	var notification_count := notifications.size()
	state._check_missions()
	_assert_true(notifications.size() == notification_count, "ready mission notifications do not repeat")

	state.reset_for_tests()
	for investment_id in state.investments:
		state.investments[investment_id].shares = 0
	state.cash_cents = 100
	state.businesses.corner_store.revenue = 100
	state.businesses.corner_store.expense = 200
	state.income_fractional = 0.0
	state._process(1.0)
	_assert_true(state.cash_cents < 100, "unprofitable businesses deduct operating losses")

	state.queue_free()
	print("ECONOMY TESTS COMPLETED. FAILURES: ", failures)
	quit(1 if failures > 0 else 0)
