class_name SpriteGen
extends RefCounted

const FACE_SIZE := 24
const ICON_SIZE := 16
const BODY_WIDTH := 20
const BODY_HEIGHT := 22

static func generate_body_texture(color: Color) -> ImageTexture:
	var img := Image.create(BODY_WIDTH, BODY_HEIGHT, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))

	var shade := color.darkened(0.25)
	var rows := BODY_HEIGHT - 3

	for row in range(rows):
		var t: float = float(row) / float(rows - 1)
		var width: float = lerp(9.0, 17.0, t)
		var x := (BODY_WIDTH - width) / 2.0
		var y := 3 + row
		var row_color := shade if row % 6 == 0 else color
		_fill_rect(img, Vector2(x, y), Vector2(width, 1), row_color)

	_fill_rect(img, Vector2(BODY_WIDTH / 2.0 - 3, 1), Vector2(6, 3), shade)

	return ImageTexture.create_from_image(img)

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

	_fill_circle(img, Vector2(FACE_SIZE / 2.0, FACE_SIZE * 0.46), FACE_SIZE * 0.46, hair)
	_fill_circle(img, Vector2(FACE_SIZE / 2.0, FACE_SIZE / 2.0 + 2), FACE_SIZE / 2.2, skin)

	var eye_color := Color8(30, 30, 30)
	_fill_rect(img, Vector2(FACE_SIZE * 0.32, FACE_SIZE * 0.45), Vector2(2, 2), eye_color)
	_fill_rect(img, Vector2(FACE_SIZE * 0.62, FACE_SIZE * 0.45), Vector2(2, 2), eye_color)

	_fill_rect(img, Vector2(FACE_SIZE * 0.4, FACE_SIZE * 0.68), Vector2(FACE_SIZE * 0.2, 2), Color8(120, 60, 60))

	if has_facial_hair:
		_fill_rect(img, Vector2(FACE_SIZE * 0.3, FACE_SIZE * 0.72), Vector2(FACE_SIZE * 0.4, 3), hair)

	return ImageTexture.create_from_image(img)

static func generate_player_icon_texture() -> ImageTexture:
	var img := Image.create(FACE_SIZE, FACE_SIZE, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))

	var center_x := FACE_SIZE / 2.0
	var skin := Color8(196, 148, 110)
	var hat := Color8(30, 48, 88)
	var sparkle := Color8(220, 228, 245)
	var brow := Color8(230, 230, 228)
	var eye := Color8(35, 25, 20)
	var beard := Color8(235, 235, 230)
	var beard_shadow := Color8(205, 205, 198)

	_fill_circle(img, Vector2(center_x, 13), 7.0, skin)

	_fill_circle(img, Vector2(center_x, 22), 6.5, beard_shadow)
	_fill_circle(img, Vector2(center_x, 21), 6.0, beard)
	_fill_rect(img, Vector2(6, 16), Vector2(12, 4), beard)

	_fill_circle(img, Vector2(center_x, 6), 8.0, hat)
	_fill_rect(img, Vector2(2, 8), Vector2(20, 4), hat)

	var sparkle_points := [
		Vector2(6, 4), Vector2(10, 2), Vector2(15, 4),
		Vector2(18, 7), Vector2(8, 8), Vector2(13, 9),
	]
	for point in sparkle_points:
		_fill_circle(img, point, 0.8, sparkle)

	_fill_rect(img, Vector2(7, 13), Vector2(4, 1), brow)
	_fill_rect(img, Vector2(13, 13), Vector2(4, 1), brow)

	_fill_rect(img, Vector2(8, 15), Vector2(2, 2), eye)
	_fill_rect(img, Vector2(14, 15), Vector2(2, 2), eye)

	_fill_rect(img, Vector2(11, 14), Vector2(2, 3), skin.darkened(0.2))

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

static func _fill_rect(img: Image, top_left: Vector2, size: Vector2, color: Color) -> void:
	var min_x := int(max(top_left.x, 0))
	var max_x := int(min(top_left.x + size.x, img.get_width()))
	var min_y := int(max(top_left.y, 0))
	var max_y := int(min(top_left.y + size.y, img.get_height()))

	for y in range(min_y, max_y):
		for x in range(min_x, max_x):
			img.set_pixel(x, y, color)
