extends RefCounted
## One appearance travels from the editor to the road and into the clinic.
## Only save the seven integer keys, not the drawing instance. All animation is
## sampled from gameplay time, so a paused frame and a restored pose are stable.
##
## Portrait hair and jackets are recut, relit derivatives of assets/series/driver95.
## Faces, expressions, the side and overhead characters, gear and bicycle are
## original pixel art. Atlases are lossless PortableCompressedTexture2D resources.
const PORTRAITS: Texture2D = preload("res://escape/actors/portraits11.res")
const FACE_COLUMNS := 16

const OPTIONS := {
	"sex": ["男", "女"],
	"face": ["鹅蛋脸", "方颌浅疤", "尖脸雀斑", "高颧泪痣", "圆脸鼻贴"],
	"skin": ["暖杏", "浅桃", "蜜糖", "小麦", "铜棕", "深褐"],
	"hair": ["风吹碎发", "后梳短发", "短寸", "中分微卷", "刺猬头", "斜刘海", "丸子头", "高马尾", "侧编辫", "齐刘海", "半束短发", "蓬松卷发"],
	"dye": ["墨黑", "栗棕", "赤铜", "麦金", "银灰", "暮紫", "靛蓝", "松绿"],
	"eyes": ["琥珀", "湖蓝", "苔绿", "烟灰", "藤紫", "赤褐"],
	"coat": ["围巾皮衣", "机修工装", "橄榄猎装", "救护橙衣", "机车皮衣", "白色医服", "红格衬衫", "沙色风衣", "青绿车服", "明黄雨衣"]
}
const EXPRESSIONS := {"calm": 0, "hurt": 1, "alert": 2, "smile": 3, "tired": 4}


func options() -> Dictionary:
	return OPTIONS.duplicate(true)


func random_look(rng: RandomNumberGenerator) -> Dictionary:
	var look := {}
	for key in OPTIONS:
		look[key] = rng.randi_range(0, OPTIONS[key].size() - 1)
	return look


func _safe_look(look: Dictionary) -> Dictionary:
	var result := {}
	for key in OPTIONS:
		var value: Variant = look.get(key, 0)
		result[key] = clampi(value, 0, OPTIONS[key].size() - 1) if value is int else 0
	return result


func normalize_look(look: Dictionary) -> Dictionary:
	# Migrate partial or old saves to the complete seven-key appearance shape.
	return _safe_look(look)


func _portrait_part(c: CanvasItem, base: Vector2, zoom: float, index: int, columns: int,
		row: int, size: Vector2, offset: Vector2) -> void:
	var uv := Vector2(index % columns, floori(float(index) / columns)) * size
	c.draw_texture_rect_region(PORTRAITS, Rect2(base + offset * zoom, size * zoom),
			Rect2(uv + Vector2(0, row), size))


func portrait(c: CanvasItem, rect: Rect2, look: Dictionary, mood: String = "calm") -> void:
	var side := minf(rect.size.x, rect.size.y)
	if side <= 0.0:
		return
	var v := _safe_look(look)
	var base := rect.end - Vector2(0.5 * (rect.size.x + side), side)
	var zoom := side / 160.0
	var expression: int = EXPRESSIONS.get(mood, 0)
	# The head atlas is 1600 px wide with 100 px tiles, so it has 16 columns.
	# Using 20 here sampled the transparent gap and occasionally the next layer.
	_portrait_part(c, base, zoom, v.sex * 30 + v.face * 6 + v.skin, FACE_COLUMNS,
			1160, Vector2(100, 136), Vector2(32, 16))
	_portrait_part(c, base, zoom, v.sex * 10 + v.coat, 10,
			1704, Vector2(160, 60), Vector2(0, 100))
	_portrait_part(c, base, zoom, v.sex * 30 + expression * 6 + v.eyes, 20,
			1824, Vector2(80, 64), Vector2(44, 44))
	_portrait_part(c, base, zoom, v.hair * 8 + v.dye, 10,
			0, Vector2(144, 116), Vector2(16, 0))


var _figure := preload("res://escape/actors/figure.gd").new()


## Ground-centred pose, phase in radians, speed in km/h, aim in screen space.
## Optional cargo overrides the load pictured on the rear rack. wheel_phase is
## independent of the freewheel. Passing identical options repeats a still.
func paint(c: CanvasItem, pos: Vector2, look: Dictionary, opt: Dictionary) -> void:
	_figure.paint(c, pos, _safe_look(look), opt)


func overhead(c: CanvasItem, pos: Vector2, look: Dictionary, aim: Vector2, t: float, moving: bool, armed: bool, opt:Dictionary={}) -> void:
	_figure.overhead(c, pos, _safe_look(look), aim, t, moving, armed, opt)
