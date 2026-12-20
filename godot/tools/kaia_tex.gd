# Repaints the shepherd's coat as Kaia: black body, tan legs and face points, white chest.
# godot --headless --path godot -s res://tools/kaia_tex.gd -- <shepherd_dog_color.tga> <out.png>
extends SceneTree
func box(u: float, v: float, u0: float, u1: float, v0: float, v1: float) -> float:
	var e := .035
	return smoothstep(u0 - e, u0 + e, u) * smoothstep(u1 + e, u1 - e, u) * smoothstep(v0 - e, v0 + e, v) * smoothstep(v1 + e, v1 - e, v)
func _initialize():
	await process_frame
	var a = OS.get_cmdline_user_args()
	var img := Image.load_from_file(a[0])
	img.resize(512, 512, Image.INTERPOLATE_LANCZOS)
	img.convert(Image.FORMAT_RGB8)
	for y in 512:
		for x in 512:
			var u := x / 511.0; var v := y / 511.0
			var c := img.get_pixel(x, y)
			var lum := c.get_luminance()
			var keep: float = max(box(u, v, .37, .52, -.1, .15), box(u, v, .37, .52, .85, 1.1))
			keep = max(keep, max(box(u, v, .84, 1.1, -.1, .22), box(u, v, .84, 1.1, .77, 1.1)))
			keep = max(keep, box(u, v, -.1, .17, .26, .74) * .9)
			keep = max(keep, max(box(u, v, -.1, .38, -.1, .08), box(u, v, -.1, .38, .91, 1.1)))
			var chest: float = max(box(u, v, .3, .52, .19, .31), box(u, v, .3, .52, .69, .81)) * smoothstep(.3, .55, lum)
			var black := Color(lum * .2, lum * .2, lum * .22)
			var tan := Color(c.r * 1.02, c.g * .9, c.b * .75)
			var o := black.lerp(tan, keep)
			o = o.lerp(Color(.9, .88, .84) * (.6 + lum * .5), chest)
			img.set_pixel(x, y, o)
	img.save_png(a[1])
	quit()
