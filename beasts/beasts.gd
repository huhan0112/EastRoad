extends RefCounted

# Pixel atlas: 8 x 5 cells, packed by attack stage. Feet share a baseline.
const SIZE := Vector2(224, 128)
const ORIGIN := Vector2(112, 114)
const CLIPS := {"run":Vector2i(0,12), "windup":Vector2i(12,6), "strike":Vector2i(18,8), "hurt":Vector2i(26,5), "dead":Vector2i(31,8)}
var sheets: Array[Texture2D] = []

func _init():
 for file in ["hound", "boar", "hound_flash", "boar_flash"]:
  var path: String = "res://beasts/"+file+".png"
  if FileAccess.file_exists(path+".import") or not FileAccess.file_exists(path):
   sheets.append(load(path))
  else:
   sheets.append(ImageTexture.create_from_image(Image.load_from_file(path)))

func paint(node: CanvasItem, kind: int, pos: Vector2, state: String, phase: float, white: float=0.0, opacity: float=1.0):
 var clip: Vector2i = CLIPS.get(state, CLIPS["run"])
 var p := fposmod(phase, 1.0) if state == "run" else clampf(phase, 0.0, 1.0)
 var frame := clip.x + mini(clip.y-1, floori(p*clip.y))
 var area := Rect2(Vector2(frame%8, floori(frame/8.0))*SIZE, SIZE)
 var dest := Rect2(pos.round()-ORIGIN, SIZE)
 node.draw_texture_rect_region(sheets[kind], dest, area, Color(1,1,1,opacity))
 if white>0.0:
  node.draw_texture_rect_region(sheets[kind+2], dest, area, Color(1,1,1,clampf(white,0.0,1.0)))
