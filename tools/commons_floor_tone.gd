extends SceneTree
## D-242 VF7: the Commons deck's petrol ground repainted pale sage, its botanical sprays kept as painted.
## The petrol reflected too little of the star's grazing light to read as a floor. Paint only: no light changes.
## Writes the toned painting beside its source, the installed floor texture, and that texture's pin.
const ART := "res://art/environment-painted-pilot/commons-finish/"
const LEVEL := "res://assets/levels/painted/commons/"
const SAGE := Color8(158, 176, 146)
const PETROL_LEVEL := 0.272 ## the source ground's median brightness
const GRAIN := 0.45 ## how much of the painted grain the new ground keeps


static func toned(src: Image) -> Image:
	var img := src.duplicate() as Image
	img.clear_mipmaps()
	img.convert(Image.FORMAT_RGB8)
	var d := img.get_data()
	for i in range(0, d.size(), 3):
		var r := d[i] / 255.0
		var g := d[i + 1] / 255.0
		var b := d[i + 2] / 255.0
		var ground := clampf((g - r + 0.016) / 0.094, 0.0, 1.0)
		if ground == 0.0:
			continue
		var v := 1.0 + ((r + g + b) / 3.0 / PETROL_LEVEL - 1.0) * GRAIN
		d[i] = int(roundf(clampf(lerpf(r, SAGE.r * v, ground), 0.0, 1.0) * 255.0))
		d[i + 1] = int(roundf(clampf(lerpf(g, SAGE.g * v, ground), 0.0, 1.0) * 255.0))
		d[i + 2] = int(roundf(clampf(lerpf(b, SAGE.b * v, ground), 0.0, 1.0) * 255.0))
	return Image.create_from_data(img.get_width(), img.get_height(), false, Image.FORMAT_RGB8, d)


func _initialize() -> void:
	var img := toned(Image.load_from_file(ART + "commons-floor-albedo.png"))
	img.save_png(ART + "commons-floor-sage.png")
	img.convert(Image.FORMAT_RGBA8)
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	tex.take_over_path(LEVEL + "floor_atlas.res")
	ResourceSaver.save(tex, LEVEL + "floor_atlas.res", ResourceSaver.FLAG_COMPRESS)
	var text := FileAccess.get_file_as_string(LEVEL + "manifest.json")
	var was := str(JSON.parse_string(text).resources[LEVEL + "floor_atlas.res"])
	var pin := FileAccess.get_sha256(LEVEL + "floor_atlas.res")
	FileAccess.open(LEVEL + "manifest.json", FileAccess.WRITE).store_string(text.replace(was, pin))
	print("commons-floor-tone: %s -> %s" % [was.left(12), pin.left(12)])
	quit()
