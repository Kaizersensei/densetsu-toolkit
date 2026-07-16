@tool
extends Control

signal image_changed(image: Image)
signal hovered_image_position_changed(image_position: Vector2i, world_position: Vector3)

const TerrainProcgenFieldServiceScript := preload("res://addons/densetsu_authoring/tools/terrain_procgen_field_service.gd")

const VIEW_PADDING := 12.0
const MIN_ZOOM := 0.125
const MAX_ZOOM := 32.0

var field_kind: String = "biome"
var brush_radius: int = 6
var selected_key: String = ""
var painting_enabled: bool = true
var navigation_enabled: bool = true
var show_region_grid: bool = true

var _image: Image = null
var _texture: ImageTexture = null
var _painting: bool = false
var _panning: bool = false
var _zoom: float = 1.0
var _image_offset: Vector2 = Vector2.ZERO
var _field_rect: Rect2 = Rect2()
var _region_rects: Array = []
var _hover_image_position: Vector2i = Vector2i(-1, -1)
var _hover_world_position: Vector3 = Vector3.ZERO


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and _image != null and _image_offset == Vector2.ZERO:
		reset_view_to_fit()


func set_field_image(image: Image) -> void:
	_image = image.duplicate() if image != null else null
	_refresh_texture()
	reset_view_to_fit()


func get_field_image() -> Image:
	return _image.duplicate() if _image != null else null


func set_field_context(field_rect: Rect2, region_rects: Array) -> void:
	_field_rect = field_rect
	_region_rects = region_rects.duplicate(true)
	queue_redraw()


func clear_to_color(color: Color) -> void:
	if _image == null:
		return
	_image.fill(color)
	_refresh_texture()
	queue_redraw()
	image_changed.emit(_image)


func reset_view_to_fit() -> void:
	if _image == null or _image.is_empty():
		_zoom = 1.0
		_image_offset = Vector2.ZERO
		queue_redraw()
		return
	var usable_size := size - Vector2.ONE * VIEW_PADDING * 2.0
	if usable_size.x <= 1.0 or usable_size.y <= 1.0:
		return
	var image_size := Vector2(_image.get_width(), _image.get_height())
	_zoom = clampf(minf(usable_size.x / image_size.x, usable_size.y / image_size.y), MIN_ZOOM, MAX_ZOOM)
	var draw_size := image_size * _zoom
	_image_offset = ((size - draw_size) * 0.5).round()
	queue_redraw()


func set_zoom(zoom_value: float) -> void:
	_zoom = clampf(zoom_value, MIN_ZOOM, MAX_ZOOM)
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if _image == null:
		return
	if event is InputEventMouseButton:
		var mouse_button := event as InputEventMouseButton
		match mouse_button.button_index:
			MOUSE_BUTTON_LEFT:
				if not painting_enabled:
					_update_hover_from_local(mouse_button.position)
					return
				_painting = mouse_button.pressed
				if _painting:
					_paint_at(mouse_button.position)
				else:
					_update_hover_from_local(mouse_button.position)
			MOUSE_BUTTON_MIDDLE, MOUSE_BUTTON_RIGHT:
				if not navigation_enabled:
					return
				_panning = mouse_button.pressed
			MOUSE_BUTTON_WHEEL_UP:
				if not navigation_enabled:
					return
				if mouse_button.pressed:
					_zoom_around_point(1.15, mouse_button.position)
			MOUSE_BUTTON_WHEEL_DOWN:
				if not navigation_enabled:
					return
				if mouse_button.pressed:
					_zoom_around_point(1.0 / 1.15, mouse_button.position)
	elif event is InputEventMouseMotion:
		var mouse_motion := event as InputEventMouseMotion
		if _panning:
			_image_offset += mouse_motion.relative
			queue_redraw()
		elif _painting:
			_paint_at(mouse_motion.position)
		else:
			_update_hover_from_local(mouse_motion.position)


func _draw() -> void:
	var image_rect := _image_draw_rect()
	if image_rect.size.x <= 0.0 or image_rect.size.y <= 0.0:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.12, 0.12, 0.12, 1.0), true)
	if _texture != null:
		draw_texture_rect(_texture, image_rect, false)
		draw_rect(image_rect, Color(0.85, 0.85, 0.85, 0.3), false, 1.0)
		if show_region_grid:
			_draw_region_grid(image_rect)
		if painting_enabled and _hover_image_position.x >= 0 and _hover_image_position.y >= 0:
			var brush_center := _image_pixel_center_to_local(_hover_image_position)
			draw_arc(brush_center, float(maxi(brush_radius, 1)) * _zoom, 0.0, TAU, 48, Color(1.0, 1.0, 1.0, 0.8), 1.5)


func _paint_at(local_position: Vector2) -> void:
	if _image == null or selected_key.strip_edges().is_empty():
		return
	var image_position := _local_to_image(local_position)
	if image_position.x < 0 or image_position.y < 0:
		return
	var service: RefCounted = TerrainProcgenFieldServiceScript.new()
	var color: Color = service.call("color_for_key", field_kind, selected_key)
	for y in range(image_position.y - brush_radius, image_position.y + brush_radius + 1):
		if y < 0 or y >= _image.get_height():
			continue
		for x in range(image_position.x - brush_radius, image_position.x + brush_radius + 1):
			if x < 0 or x >= _image.get_width():
				continue
			if Vector2(float(x - image_position.x), float(y - image_position.y)).length() <= float(brush_radius):
				_image.set_pixel(x, y, color)
	_refresh_texture()
	_update_hover_from_local(local_position)
	queue_redraw()
	image_changed.emit(_image)


func _refresh_texture() -> void:
	if _image == null:
		_texture = null
		return
	# Field images can change resolution with region selection or scope changes.
	# Recreate the texture instead of assuming `update()` is always size-compatible.
	_texture = ImageTexture.create_from_image(_image)


func _zoom_around_point(multiplier: float, local_position: Vector2) -> void:
	var before := _local_to_image_fraction(local_position)
	var old_zoom := _zoom
	_zoom = clampf(_zoom * multiplier, MIN_ZOOM, MAX_ZOOM)
	if is_equal_approx(old_zoom, _zoom):
		return
	var image_size := Vector2(_image.get_width(), _image.get_height())
	var new_draw_size := image_size * _zoom
	_image_offset = local_position - Vector2(before.x * new_draw_size.x, before.y * new_draw_size.y)
	queue_redraw()


func _image_draw_rect() -> Rect2:
	if _image == null or _image.is_empty():
		return Rect2()
	var image_size := Vector2(_image.get_width(), _image.get_height()) * _zoom
	return Rect2(_image_offset, image_size)


func _local_to_image(local_position: Vector2) -> Vector2i:
	var image_rect := _image_draw_rect()
	if image_rect.size.x <= 0.0 or image_rect.size.y <= 0.0:
		return Vector2i(-1, -1)
	var uv := (local_position - image_rect.position) / image_rect.size
	if uv.x < 0.0 or uv.y < 0.0 or uv.x > 1.0 or uv.y > 1.0:
		return Vector2i(-1, -1)
	return Vector2i(
		clampi(int(floor(uv.x * float(_image.get_width()))), 0, maxi(_image.get_width() - 1, 0)),
		clampi(int(floor(uv.y * float(_image.get_height()))), 0, maxi(_image.get_height() - 1, 0))
	)


func _local_to_image_fraction(local_position: Vector2) -> Vector2:
	var image_rect := _image_draw_rect()
	if image_rect.size.x <= 0.0 or image_rect.size.y <= 0.0:
		return Vector2.ZERO
	var uv := (local_position - image_rect.position) / image_rect.size
	return Vector2(clampf(uv.x, 0.0, 1.0), clampf(uv.y, 0.0, 1.0))


func _image_pixel_center_to_local(image_position: Vector2i) -> Vector2:
	var image_rect := _image_draw_rect()
	if image_rect.size.x <= 0.0 or image_rect.size.y <= 0.0:
		return Vector2.ZERO
	var pixel_size := Vector2(image_rect.size.x / float(maxi(_image.get_width(), 1)), image_rect.size.y / float(maxi(_image.get_height(), 1)))
	return image_rect.position + Vector2(float(image_position.x), float(image_position.y)) * pixel_size + pixel_size * 0.5


func _update_hover_from_local(local_position: Vector2) -> void:
	var image_position := _local_to_image(local_position)
	if image_position == _hover_image_position and image_position.x >= 0:
		return
	_hover_image_position = image_position
	_hover_world_position = _world_from_image_position(image_position)
	queue_redraw()
	hovered_image_position_changed.emit(_hover_image_position, _hover_world_position)


func _world_from_image_position(image_position: Vector2i) -> Vector3:
	if _image == null or _image.is_empty() or image_position.x < 0 or image_position.y < 0:
		return Vector3.ZERO
	if absf(_field_rect.size.x) <= 0.0001 or absf(_field_rect.size.y) <= 0.0001:
		return Vector3.ZERO
	var u := float(image_position.x) / float(maxi(_image.get_width() - 1, 1))
	var v := float(image_position.y) / float(maxi(_image.get_height() - 1, 1))
	return Vector3(
		_field_rect.position.x + _field_rect.size.x * u,
		0.0,
		_field_rect.position.y + _field_rect.size.y * v
	)


func _draw_region_grid(image_rect: Rect2) -> void:
	if _region_rects.is_empty() or absf(_field_rect.size.x) <= 0.0001 or absf(_field_rect.size.y) <= 0.0001:
		return
	var grid_color := Color(1.0, 1.0, 1.0, 0.18)
	for rect_any in _region_rects:
		if not (rect_any is Rect2):
			continue
		var world_rect := rect_any as Rect2
		var min_uv := Vector2(
			(world_rect.position.x - _field_rect.position.x) / _field_rect.size.x,
			(world_rect.position.y - _field_rect.position.y) / _field_rect.size.y
		)
		var max_uv := Vector2(
			(world_rect.position.x + world_rect.size.x - _field_rect.position.x) / _field_rect.size.x,
			(world_rect.position.y + world_rect.size.y - _field_rect.position.y) / _field_rect.size.y
		)
		var region_rect := Rect2(
			image_rect.position + Vector2(min_uv.x * image_rect.size.x, min_uv.y * image_rect.size.y),
			Vector2((max_uv.x - min_uv.x) * image_rect.size.x, (max_uv.y - min_uv.y) * image_rect.size.y)
		)
		draw_rect(region_rect, grid_color, false, 1.0)
