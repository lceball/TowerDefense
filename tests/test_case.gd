class_name TestCase
extends RefCounted
## Minimal base class for the in-project test runner.
## The runner gives every test its own instance of the suite script.

var failures: Array[String] = []
var tree: SceneTree
var root: Window

var _current_test := ""


func before_each() -> void:
	pass


func after_each() -> void:
	pass


func check(condition: bool, message := "condition failed") -> void:
	if not condition:
		failures.append("%s: %s" % [_current_test, message])


func check_eq(actual: Variant, expected: Variant, message := "") -> void:
	if actual != expected:
		var suffix := "" if message.is_empty() else " (%s)" % message
		failures.append("%s: expected <%s>, got <%s>%s" % [_current_test, str(expected), str(actual), suffix])


func check_almost_eq(actual: float, expected: float, tolerance := 0.001, message := "") -> void:
	if absf(actual - expected) > tolerance:
		var suffix := "" if message.is_empty() else " (%s)" % message
		failures.append("%s: expected <%s> +/- %s, got <%s>%s" % [_current_test, str(expected), str(tolerance), str(actual), suffix])


func check_null(value: Variant, message := "") -> void:
	if value != null:
		var suffix := "" if message.is_empty() else " (%s)" % message
		failures.append("%s: expected null, got <%s>%s" % [_current_test, str(value), suffix])


func check_not_null(value: Variant, message := "") -> void:
	if value == null:
		var suffix := "" if message.is_empty() else " (%s)" % message
		failures.append("%s: expected a value, got null%s" % [_current_test, suffix])


## Sammelt alle sichtbaren Texte (Label, RichTextLabel, Button) unterhalb eines Knotens.
func collect_texts(node: Node) -> Array[String]:
	var texts: Array[String] = []
	_collect_texts(node, texts)
	return texts


func has_text(node: Node, needle: String) -> bool:
	for text in collect_texts(node):
		if text.contains(needle):
			return true
	return false


func _collect_texts(node: Node, texts: Array[String]) -> void:
	if node is Label:
		texts.append((node as Label).text)
	elif node is RichTextLabel:
		texts.append((node as RichTextLabel).text)
	elif node is Button:
		var button_text := (node as Button).text
		if not button_text.is_empty():
			texts.append(button_text)
	for child in node.get_children():
		_collect_texts(child, texts)
