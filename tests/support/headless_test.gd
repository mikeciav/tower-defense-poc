extends SceneTree
## Base for headless tests. Subclasses override run_tests() and call expect() / expect_eq().

var _failed := false


func _initialize() -> void:
	_run.call_deferred()


func run_tests() -> void:
	expect(false, "run_tests() is not overridden")


func expect(condition: bool, message: String) -> void:
	if not condition:
		_failed = true
		print("FAIL: " + message)


## For a test that can't run yet. Prints a visible SKIP line instead of passing silently.
func skip(reason: String) -> void:
	print("SKIP: " + reason)


func expect_eq(actual: Variant, expected: Variant, message: String) -> void:
	expect(actual == expected, "%s: expected %s, got %s" % [message, expected, actual])


## Waves with only normal creeps, for tests that don't care about types.
func normal_waves(counts: Array[int]) -> Array[Dictionary]:
	var waves: Array[Dictionary] = []
	for count in counts:
		waves.append({"normal": count})
	return waves


func _run() -> void:
	await run_tests()
	if _failed:
		quit(1)
	else:
		print("PASS: " + (get_script() as Script).resource_path.get_file().get_basename())
		quit(0)
