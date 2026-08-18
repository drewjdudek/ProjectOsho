class_name SpriteGen
extends RefCounted

const FACE_SIZE := 24
const ICON_SIZE := 16

static func generate_face_texture(seed_value: int) -> ImageTexture:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value

	var img := Image.create(FACE_SIZE, FACE_SIZE, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))

	var skin_tones := [
		Color8(255, 224, 189),
		Color8(241, 194, 125),
		Color8(224, 172, 105),
		Color8(198, 134, 66),
		Color8(141, 85, 36),
	]
	var hair_colors := [
		Color8(20, 20, 20),
		Color8(90, 60, 30),
		Color8(180, 150, 60),
		Color8(140, 30, 20),
		Color8(200, 200, 200),
	]

	var skin: Color = skin_tones[rng.randi_range(0, skin_tones.size() - 1)]
	var hair: Color = hair_colors[rng.randi_range(0, hair_colors.size() - 1)]
	var has_facial_hair := rng.randf() < 0.3

	_fill_circle(img, Vector2(FACE_SIZE / 2.0, FACE_SIZE / 2.0 + 2), FACE_SIZE / 2.2, skin)
	_fill_rect(img, Vector2(2, 0), Vector2(FACE_SIZE - 4, 6), hair)

	var eye_color := Color8(30, 30, 30)
	_fill_rect(img, Vector2(FACE_SIZE * 0.32, FACE_SIZE * 0.45), Vector2(2, 2), eye_color)
	_fill_rect(img, Vector2(FACE_SIZE * 0.62, FACE_SIZE * 0.45), Vector2(2, 2), eye_color)

	_fill_rect(img, Vector2(FACE_SIZE * 0.4, FACE_SIZE * 0.68), Vector2(FACE_SIZE * 0.2, 2), Color8(120, 60, 60))

	if has_facial_hair:
		_fill_rect(img, Vector2(FACE_SIZE * 0.3, FACE_SIZE * 0.72), Vector2(FACE_SIZE * 0.4, 3), hair)

	return ImageTexture.create_from_image(img)

static func generate_god_icon_texture() -> ImageTexture:
	var img := Image.create(FACE_SIZE, FACE_SIZE, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))

	var center := Vector2(FACE_SIZE / 2.0, FACE_SIZE / 2.0)
	var gold := Color8(255, 205, 50)
	var white := Color8(255, 255, 245)
	var pupil := Color8(25, 15, 45)

	for angle_deg in range(0, 360, 45):
		var angle := deg_to_rad(float(angle_deg))
		var dir := Vector2(cos(angle), sin(angle))
		var ray_point := center + dir * (FACE_SIZE * 0.46)
		_fill_circle(img, ray_point, 1.6, gold)

	_fill_ring(img, center, FACE_SIZE * 0.40, FACE_SIZE * 0.33, gold)
	_fill_circle(img, center, FACE_SIZE * 0.24, white)
	_fill_circle(img, center, FACE_SIZE * 0.10, pupil)

	return ImageTexture.create_from_image(img)

static func generate_icon_texture(kind: String) -> ImageTexture:
	var img := Image.create(ICON_SIZE, ICON_SIZE, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))

	if kind == "cult":
		_fill_circle(img, Vector2(8, 8), 6, Color8(160, 30, 200))
		_fill_circle(img, Vector2(8, 8), 3, Color8(255, 255, 255))
	elif kind == "locked":
		_fill_rect(img, Vector2(4, 7), Vector2(8, 7), Color8(200, 40, 40))
		_fill_rect(img, Vector2(6, 3), Vector2(4, 5), Color8(80, 80, 80))

	return ImageTexture.create_from_image(img)

static func _fill_circle(img: Image, center: Vector2, radius: float, color: Color) -> void:
	var min_x := int(max(center.x - radius, 0))
	var max_x := int(min(center.x + radius, img.get_width() - 1))
	var min_y := int(max(center.y - radius, 0))
	var max_y := int(min(center.y + radius, img.get_height() - 1))

	for y in range(min_y, max_y + 1):
		for x in range(min_x, max_x + 1):
			if Vector2(x, y).distance_to(center) <= radius:
				img.set_pixel(x, y, color)

static func _fill_ring(img: Image, center: Vector2, outer_radius: float, inner_radius: float, color: Color) -> void:
	var min_x := int(max(center.x - outer_radius, 0))
	var max_x := int(min(center.x + outer_radius, img.get_width() - 1))
	var min_y := int(max(center.y - outer_radius, 0))
	var max_y := int(min(center.y + outer_radius, img.get_height() - 1))

	for y in range(min_y, max_y + 1):
		for x in range(min_x, max_x + 1):
			var dist := Vector2(x, y).distance_to(center)
			if dist <= outer_radius and dist >= inner_radius:
				img.set_pixel(x, y, color)

static func _fill_rect(img: Image, top_left: Vector2, size: Vector2, color: Color) -> void:
	var min_x := int(max(top_left.x, 0))
	var max_x := int(min(top_left.x + size.x, img.get_width()))
	var min_y := int(max(top_left.y, 0))
	var max_y := int(min(top_left.y + size.y, img.get_height()))

	for y in range(min_y, max_y):
		for x in range(min_x, max_x):
			img.set_pixel(x, y, color)
