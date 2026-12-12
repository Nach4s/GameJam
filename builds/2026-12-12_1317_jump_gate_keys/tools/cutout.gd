extends SceneTree
# Cuts sprites out of a pixelcore sheet: pixelcore has no alpha, so a sprite is shot on sky only in two views,
# final and depth; every px whose depth is black (the sky) becomes transparent. Then each row of cells is saved
# as one strip PNG (frames side by side), ready for an AtlasTexture per frame.
#
#   godot --headless --script res://tools/cutout.gd -- <final.png> <depth.png> <out_dir> <cell> <name:frames,...>
#   e.g.  ... -- art/hero/out/frames.png art/hero/out/frames_depth.png godot/art/hero 64 idle:4,walk:8,throw:6
# A spec name@x,y,w,h saves that rect of the sheet instead (props of any size), and does not use up a row:
#   ... -- art/props/out/props.png art/props/out/props_depth.png godot/art/props 0 desk@0,0,410,52,ruler@420,0,10,168
# Paths are absolute or relative to the folder Godot was started in. Rows are read top to bottom in the list's order.
# Prints CUTOUT: OK / FAIL; exit code 0 / 1.

const DEPTH_MIN := 0.02   # depth (red channel, 0..1) under this is sky


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() < 5:
		push_error("usage: -- <final.png> <depth.png> <out_dir> <cell> <name:frames,...>")
		quit(1)
		return
	var fin := Image.load_from_file(_abs(a[0]))
	var dep := Image.load_from_file(_abs(a[1]))
	if fin == null or dep == null or fin.get_size() != dep.get_size():
		push_error("cutout: cannot read the two views, or their sizes differ")
		quit(1)
		return
	fin.convert(Image.FORMAT_RGBA8)
	dep.convert(Image.FORMAT_RGBA8)
	var kept := 0
	for y in fin.get_height():
		for x in fin.get_width():
			if dep.get_pixel(x, y).r < DEPTH_MIN:
				fin.set_pixel(x, y, Color(0, 0, 0, 0))
			else:
				var c := fin.get_pixel(x, y)
				c.a = 1.0
				fin.set_pixel(x, y, c)
				kept += 1
	var out_dir := _abs(a[2])
	DirAccess.make_dir_recursive_absolute(out_dir)
	var cell := int(a[3])
	var row := 0
	var specs: PackedStringArray = a[4].split(",")
	var si := 0
	while si < specs.size():
		var spec: String = specs[si]
		si += 1
		if spec.contains("@"):
			var nums: Array = []
			for k in 4:
				nums.append(int(specs[si - 1 + k].get_slice("@", 1) if k == 0 else specs[si - 1 + k]))
			si += 3
			var rp := out_dir.path_join(spec.get_slice("@", 0) + ".png")
			var re := fin.get_region(Rect2i(nums[0], nums[1], nums[2], nums[3])).save_png(rp)
			print("%s  %s  %dx%d" % ["ok  " if re == OK else "FAIL", rp, nums[2], nums[3]])
			if re != OK:
				quit(1)
				return
			continue
		var nm := spec.get_slice(":", 0)
		var n := int(spec.get_slice(":", 1))
		var strip := fin.get_region(Rect2i(0, row * cell, n * cell, cell))
		var path := out_dir.path_join(nm + ".png")
		var err := strip.save_png(path)
		print("%s  %s  %d frames of %d px" % ["ok  " if err == OK else "FAIL", path, n, cell])
		if err != OK:
			quit(1)
			return
		row += 1
	print("CUTOUT: OK (%d opaque px)" % kept)
	quit(0)


func _abs(p: String) -> String:
	if p.is_absolute_path():
		return p
	return OS.get_environment("PWD").path_join(p) if OS.has_environment("PWD") else ProjectSettings.globalize_path("res://").path_join("..").path_join(p)
