class_name Screen
extends Control
## Base for full-screen views managed by Main.

var main: Control

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	visible = false

func enter() -> void:
	pass

func exit() -> void:
	pass
