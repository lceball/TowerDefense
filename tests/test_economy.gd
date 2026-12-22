extends TestCase
## Tests for the resource and lives system.


func test_starts_with_configured_values() -> void:
	var economy := Economy.new(150, 20)
	check_eq(economy.resources, 150)
	check_eq(economy.lives, 20)
	check(not economy.is_depleted())


func test_spend_reduces_resources_and_emits_signal() -> void:
	var economy := Economy.new(100, 10)
	var seen: Array[int] = []
	economy.resources_changed.connect(func(value: int) -> void: seen.append(value))
	check(economy.spend(40), "spend should succeed")
	check_eq(economy.resources, 60)
	check_eq(seen.size(), 1)
	check_eq(seen[0], 60)


func test_spend_fails_without_enough_resources() -> void:
	var economy := Economy.new(30, 10)
	var emitted := [0]
	economy.resources_changed.connect(func(_value: int) -> void: emitted[0] += 1)
	check(not economy.spend(50), "spend should fail")
	check_eq(economy.resources, 30)
	check_eq(emitted[0], 0)


func test_spend_rejects_negative_costs() -> void:
	var economy := Economy.new(30, 10)
	check(not economy.spend(-5))
	check_eq(economy.resources, 30)


func test_can_afford_checks_resources() -> void:
	var economy := Economy.new(50, 10)
	check(economy.can_afford(50))
	check(not economy.can_afford(51))


func test_earn_adds_resources_and_emits_signal() -> void:
	var economy := Economy.new(30, 10)
	var seen: Array[int] = []
	economy.resources_changed.connect(func(value: int) -> void: seen.append(value))
	economy.earn(12)
	check_eq(economy.resources, 42)
	check_eq(seen.size(), 1)
	check_eq(seen[0], 42)


func test_earn_ignores_non_positive_amounts() -> void:
	var economy := Economy.new(30, 10)
	economy.earn(0)
	economy.earn(-10)
	check_eq(economy.resources, 30)


func test_lose_lives_clamps_to_zero_and_emits_depleted_once() -> void:
	var economy := Economy.new(0, 2)
	var depleted := [0]
	economy.depleted.connect(func() -> void: depleted[0] += 1)
	economy.lose_lives(1)
	check_eq(economy.lives, 1)
	check_eq(depleted[0], 0)
	economy.lose_lives(5)
	check_eq(economy.lives, 0)
	check(economy.is_depleted())
	check_eq(depleted[0], 1)
	economy.lose_lives(1)
	check_eq(economy.lives, 0)
	check_eq(depleted[0], 1)
