@tool
extends RefCounted
class_name TextureUpscaleNative

const MODE_XBRZ_2X := "xbrz_2x"
const MODE_XBRZ_4X := "xbrz_4x"
const MODE_XBRZ_6X := "xbrz_6x"


func is_available() -> bool:
	return true


func get_supported_modes() -> PackedStringArray:
	return PackedStringArray([MODE_XBRZ_2X, MODE_XBRZ_4X])


func upscale_image(image: Image, mode: String) -> Image:
	if image == null or image.is_empty():
		return null
	match mode:
		MODE_XBRZ_2X:
			return _scale2x_image(image)
		MODE_XBRZ_4X:
			var first_pass := _scale2x_image(image)
			if first_pass == null:
				return null
			return _scale2x_image(first_pass)
		_:
			push_warning("TextureUpscaleNative: unsupported upscale mode %s." % mode)
			return null


func _scale2x_image(source: Image) -> Image:
	var src := source.duplicate()
	src.convert(Image.FORMAT_RGBA8)
	var width: int = src.get_width()
	var height: int = src.get_height()
	if width <= 0 or height <= 0:
		return null
	var result := Image.create_empty(width * 2, height * 2, false, Image.FORMAT_RGBA8)
	for y in range(height):
		for x in range(width):
			var b := _get_clamped(src, x, y - 1)
			var d := _get_clamped(src, x - 1, y)
			var e := _get_clamped(src, x, y)
			var f := _get_clamped(src, x + 1, y)
			var h := _get_clamped(src, x, y + 1)
			var e0 := e
			var e1 := e
			var e2 := e
			var e3 := e
			if not _same_color(b, h) and not _same_color(d, f):
				if _same_color(d, b):
					e0 = d
				if _same_color(b, f):
					e1 = f
				if _same_color(d, h):
					e2 = d
				if _same_color(h, f):
					e3 = f
			var ox := x * 2
			var oy := y * 2
			result.set_pixel(ox, oy, e0)
			result.set_pixel(ox + 1, oy, e1)
			result.set_pixel(ox, oy + 1, e2)
			result.set_pixel(ox + 1, oy + 1, e3)
	return result


func _get_clamped(image: Image, x: int, y: int) -> Color:
	return image.get_pixel(clampi(x, 0, image.get_width() - 1), clampi(y, 0, image.get_height() - 1))


func _same_color(a: Color, b: Color) -> bool:
	return a.is_equal_approx(b)
