@tool
extends AcceptDialog

signal field_image_changed(image: Image)
signal brush_radius_changed(field_kind: String, radius: int)
signal selected_key_changed(field_kind: String, key: String)

const ProcgenFieldCanvasScript := preload("res://addons/densetsu_authoring/ui/procgen_field_canvas.gd")

var field_kind: String = ""

var _canvas: Control = null
var _palette_option: OptionButton = null
var _brush_spin: SpinBox = null
var _status_label: Label = null


func configure(kind: String, title_text: String, palette: Array) -> void:
	field_kind = kind
	title = title_text
	if _canvas == null:
		_build_ui()
	_canvas.set("field_kind", kind)
	_palette_option.clear()
	for entry_any in palette:
		if not (entry_any is Dictionary):
			continue
		var entry := entry_any as Dictionary
		var item_index := _palette_option.item_count
		_palette_option.add_item(String(entry.get("label", entry.get("key", ""))))
		_palette_option.set_item_metadata(item_index, String(entry.get("key", "")))
	if _palette_option.item_count > 0:
		_palette_option.select(0)
		var default_key := String(_palette_option.get_item_metadata(0))
		if _canvas != null:
			_canvas.set("selected_key", default_key)


func set_field_image(image: Image, field_rect: Rect2, region_rects: Array) -> void:
	if _canvas == null:
		return
	_canvas.call("set_field_context", field_rect, region_rects)
	_canvas.call("set_field_image", image)


func set_selected_key(key: String) -> void:
	if _canvas != null:
		_canvas.set("selected_key", key)
	if _palette_option == null:
		return
	var normalized := key.strip_edges().to_lower()
	for index in range(_palette_option.item_count):
		if String(_palette_option.get_item_metadata(index)).strip_edges().to_lower() == normalized:
			_palette_option.select(index)
			break


func set_brush_radius(radius: int) -> void:
	if _canvas != null:
		_canvas.set("brush_radius", maxi(radius, 1))
	if _brush_spin != null:
		_brush_spin.value = maxi(radius, 1)


func popup_field_editor() -> void:
	popup_centered_clamped(Vector2i(1180, 820), 0.85)
	if _canvas != null and _canvas.has_method("reset_view_to_fit"):
		_canvas.call_deferred("reset_view_to_fit")


func _build_ui() -> void:
	dialog_text = ""
	unresizable = false
	min_size = Vector2i(780, 560)
	get_ok_button().text = "Close"

	var root := VBoxContainer.new()
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(root)

	var toolbar := HBoxContainer.new()
	root.add_child(toolbar)

	var palette_label := Label.new()
	palette_label.text = "Paint key"
	toolbar.add_child(palette_label)

	_palette_option = OptionButton.new()
	_palette_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_palette_option.item_selected.connect(_palette_selected)
	toolbar.add_child(_palette_option)

	var brush_label := Label.new()
	brush_label.text = "Brush"
	toolbar.add_child(brush_label)

	_brush_spin = SpinBox.new()
	_brush_spin.min_value = 1.0
	_brush_spin.max_value = 128.0
	_brush_spin.step = 1.0
	_brush_spin.value = 8.0
	_brush_spin.custom_minimum_size = Vector2(80, 0)
	_brush_spin.value_changed.connect(_brush_value_changed)
	toolbar.add_child(_brush_spin)

	var fit_button := Button.new()
	fit_button.text = "Fit"
	fit_button.pressed.connect(_fit_pressed)
	toolbar.add_child(fit_button)

	_status_label = Label.new()
	_status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	root.add_child(_status_label)

	_canvas = ProcgenFieldCanvasScript.new()
	_canvas.set("painting_enabled", true)
	_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_canvas.custom_minimum_size = Vector2(760, 500)
	_canvas.image_changed.connect(_canvas_image_changed)
	_canvas.hovered_image_position_changed.connect(_canvas_hover_changed)
	root.add_child(_canvas)


func _palette_selected(index: int) -> void:
	if _palette_option == null or index < 0 or index >= _palette_option.item_count:
		return
	var key := String(_palette_option.get_item_metadata(index))
	if _canvas != null:
		_canvas.set("selected_key", key)
	selected_key_changed.emit(field_kind, key)


func _brush_value_changed(value: float) -> void:
	var radius := maxi(int(round(value)), 1)
	if _canvas != null:
		_canvas.set("brush_radius", radius)
	brush_radius_changed.emit(field_kind, radius)


func _fit_pressed() -> void:
	if _canvas != null and _canvas.has_method("reset_view_to_fit"):
		_canvas.call("reset_view_to_fit")


func _canvas_image_changed(image: Image) -> void:
	field_image_changed.emit(image)


func _canvas_hover_changed(image_position: Vector2i, world_position: Vector3) -> void:
	if _status_label == null:
		return
	if image_position.x < 0 or image_position.y < 0:
		_status_label.text = ""
		return
	_status_label.text = "px %d,%d | world %.1f, %.1f" % [
		image_position.x,
		image_position.y,
		world_position.x,
		world_position.z,
	]
