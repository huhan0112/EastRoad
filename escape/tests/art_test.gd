extends SceneTree
## Verifies the clean, low-noise location sprites used by the road view.
var checks := 0
var failures := 0

func check(ok:bool, message:String) -> void:
	checks += 1
	if not ok:
		failures += 1
		if failures <= 20: push_error("art: "+message)

func _initialize() -> void:
	var assets := {
		"shop12":[400,214], "parts12":[438,219], "house12":[396,217], "ferry12":[436,194],
		"station12":[998,245], "depot12":[1012,206], "tower12":[275,295], "lookout12":[249,335],
		"toll12":[377,188], "coach12":[428,221],
	}
	for key in assets:
		var path := "res://escape/art/%s.png" % key
		var texture:Texture2D=load(path)
		var img:=texture.get_image() if texture else Image.new()
		check(not img.is_empty(),"load "+key)
		if img.is_empty(): continue
		check(img.get_width()==assets[key][0] and img.get_height()==assets[key][1],"dimensions "+key)
		var opaque := 0
		var green := 0
		for y in range(img.get_height()):
			for x in range(img.get_width()):
				var c:Color=img.get_pixel(x,y)
				if c.a>0.05:
					opaque += 1
					if c.g>0.80 and c.g>c.r*1.35 and c.g>c.b*1.35: green += 1
		check(opaque>100,"opaque pixels "+key)
		check(green==0,"green background residue "+key)
	print("ART checks=%d failures=%d"%[checks,failures])
	quit(1 if failures>0 or checks==0 else 0)
