extends RefCounted
## 纸面底图和地标共用两像素的刻度。只生成一次，不写入世界或消耗游戏随机数。
const PALETTE := {
	"#": "101c23", "s": "37464f", "l": "72878a", "b": "2f7279", "t": "71c6b8",
	"w": "fff2d7", "p": "c4cabb", "g": "ffbd65", "o": "ae6743", "r": "d35941",
	"R": "ff8061", "h": "794840", "y": "ffde88", "x": "192e35",
}
# 独立手绘的缩微图例。点和空格均为透明像素。
const TILES := {
	"shop": [
		"..ppppppppppp..",
		".bbbwwbbbwwbbb.",
		"bbbbwwbbbwwbbbb",
		".o##########ro.",
		".optttt#ll##wo.",
		".o####t#ll##ro.",
		".ooooooo##ooro.",
		".sssssssssssss.",
	],
	"house": [
		".......g...o...",
		".....ggogg.o...",
		"...ggoohooggg..",
		".ggggooooogggg.",
		"..wooooooooow..",
		"..wbww###wbbw..",
		"..wtww##gwtww..",
		"..pppp###pppp..",
		".sssssssssssss.",
	],
	"depot": [
		".......p.......",
		"....pplllpp....",
		".pplllbbblllpp.",
		"bbtttttttttttbb",
		"bblsssssssssltb",
		"bblpppppppppltb",
		"bbl#########ltb",
		"bbl#ooo##ppp#tb",
		"g#gg###gg###g#g",
	],
	"start": [
		"..........g....",
		"..........g....",
		".........gyg...",
		"..p.......h....",
		"..p.......h....",
		"..p.......h....",
		".wwrrwwrrwwrrw.",
		".prrhprrhprrhp.",
		"..l.........l..",
		"..s.........s..",
		".lll.......lll.",
	],
	"parts": [
		"...........gg..",
		"..........s..g.",
		"....g.....o..g.",
		"...gyg....oggo.",
		"..gygyg...shh..",
		".go###og..s.h..",
		"ggppwppgggs.h..",
		"hhssssssoooohh.",
		"ppwwwwwppppppp.",
		"p#lllll#s#yy#l.",
		"p#sssls#s#oo#l.",
		"l#sxgxs#s####l.",
		"s#sogos#ssllss.",
	],
	"fork": [
		"......ww.......",
		"......pp....g..",
		"..yyyyyyyyyygg.",
		"..g##gg###ggggg",
		"..oooooooooooo.",
		"......ls....o..",
		"..t...ls.......",
		".ttttttttttt...",
		"ttt#t##tt#tt...",
		".bbbbbbbbbbb...",
		"..b...ls.......",
		"......ls.......",
		".....sss.......",
	],
	"ravine": [
		"......wwrr.....",
		"......wrrr.....",
		"......lr.......",
		".....wl........",
		"....wwl........",
		"...wpplpp......",
		"..wppplppl.....",
		".s....l......g.",
		".ogggggggggggg.",
		"..ooooohhoooo..",
		"...hhhhhhhhh...",
		"tttt..bbb.tttt.",
		"...bbbb..tt....",
	],
	"trader": [
		"......gRRrr....",
		"......gRr......",
		"......o........",
		"...RRwwwRRww...",
		"..RRRwwwRRwwr..",
		".RRRwwwRRRwwwr.",
		"RRRwwwRRRRwwwrr",
		"rrhppprrhppprrh",
		".hol...yy....o.",
		".h#l...gg..pph.",
		".h#l..pss..llh.",
		".ogggggggggggo.",
		".hhhoohhhhoohh.",
		".hhhoohhhhoohh.",
	],
	"clinic": [
		".....wwwww.....",
		".....wRRRw.....",
		"...wwwRRRwww...",
		"...wRRRRRRRw...",
		"...wwwrrrwww...",
		".....wrrrw.....",
		"..pppwwwwwppp..",
		".pwwwwwwwwwwwp.",
		".p#tt#ppp#tt#l.",
		".l#bb#ppp#bb#l.",
		"lpwwwwwwwwwwwpl",
		"pppppRRRRRppppl",
		"p#yy#s###s#tt#l",
		"p#oo#sg#gs#bb#l",
		"lsssss###sssssl",
	],
	"short": [
		"...t.......g...",
		"...t......gyg..",
		".t.tt......o...",
		".tttt.t....h...",
		".bbtttt..llp...",
		"...tbb..lpppl..",
		"...bb...lsllss.",
		"..llsl.sllsssss",
		"lllsssllsssssss",
		"....oogg.......",
		"..ooo..........",
	],
	"east": [
		"....w..........",
		"....ww....w....",
		"....www...ww...",
		".....wpw..www..",
		".tttttwtw..wpw.",
		"bttttttwtw..wpw",
		"bbbbbtwtw..wpw.",
		".....wpw..www..",
		"....wpw...ww...",
		"....pw....w....",
		"....p..........",
	],
	"ridge": [
		"...w...........",
		"....ww.........",
		".....ww........",
		"......p...www..",
		".......gpp.....",
		"......pol......",
		".....w.ls......",
		"....w..ls......",
		"...w...ls......",
		".......ls..l...",
		"......lls.llp..",
		"..lp..lssllssl.",
		".llsssssllsssss",
	],
	"span": [
		".......g.......",
		"......oyg......",
		"....ooggggo....",
		"...hRRRRrrrh...",
		"...wppppplll...",
		"...poRrrrrrh...",
		"...poorrrrrh...",
		"...hlllllssh...",
		"....lss..sl....",
		"....s..ss.s....",
		"....s..ss.s....",
		"...l..s..s.l...",
		"...s.s....ss...",
		"..lls.....sll..",
	],
	"horizon": [
		".......y.......",
		"...y.......y...",
		"......ggg......",
		"....ggyyggg....",
		"..w.ggyyggg.w..",
		".wpworroorowpw.",
		"wpplpoohoowplpl",
		"lllssshhhllslsl",
		"sssssopoposssss",
		"....opooopo....",
		"...opooooopo...",
		"..opoooyooopo..",
	],
}
var paper: Texture2D
var symbols := {}

func _init() -> void:
	for key in TILES:
		var rows: Array = TILES[key]
		var icon := Image.create(19, 19, false, Image.FORMAT_RGBA8)
		var dy := floori((18 - rows.size()) * 0.5)
		for pass_id in 2:
			for y in rows.size():
				for x in rows[y].length():
					var ink: String = rows[y][x]
					if not PALETTE.has(ink):
						continue
					if pass_id == 0:
						icon.fill_rect(Rect2i(x + 1, y + dy - 1, 3, 4), Color("0b161e"))
					else:
						icon.set_pixel(x + 2, y + dy, Color(PALETTE[ink]))
		symbols[key] = ImageTexture.create_from_image(icon)
	paper = _terrain()

func _terrain() -> Texture2D:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11982
	var n := FastNoiseLite.new()
	n.seed = 110
	n.frequency = 0.023
	n.fractal_octaves = 3
	n.fractal_gain = 0.35
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	var map := Image.create(392, 176, false, Image.FORMAT_RGBA8)
	var levels := [Color("192f36"), Color("1e363b"), Color("223c3e"), Color("263f40"), Color("2a4543"), Color("2e4846")]
	var relief := PackedInt32Array()
	relief.resize(392)
	for y in 176:
		var prev := 0
		var river := 49.0 + 15.0 * sin(y * 0.061) + 2.5 * sin(y * 0.23) + 0.095 * y
		for x in 392:
			var h := n.get_noise_2d(x, y)
			var level := clampi(floori((h + 0.58) * 4.7), 0, 5)
			var ink: Color = levels[level]
			if (prev != level or relief[x] != level) and rng.randf() > 0.08:
				ink = Color("385350")
			prev = level
			relief[x] = level
			var bank := absf(x - river + h * 5.0) - sin(y * 0.025) * 1.75
			if bank < 3.2:
				ink = Color("31616a") if rng.randf() < 0.08 else Color("194351")
			elif bank < 4.1:
				ink = Color("447074")
			elif rng.randf() < 0.06:
				ink = ink.lightened(0.05)
			map.set_pixel(x, y, ink)
	# 局部松林、地形短线与废弃屋群。
	for center in [Vector2i(92, 22), Vector2i(205, 92), Vector2i(180, 146), Vector2i(276, 13), Vector2i(301, 124), Vector2i(373, 44), Vector2i(74, 151)]:
		for i in 17:
			var x: int = center.x + rng.randi_range(-17, 17)
			var y: int = center.y + rng.randi_range(-7, 7)
			map.fill_rect(Rect2i(x, y, 1, 5), Color("142e33"))
			map.fill_rect(Rect2i(x - 1, y + 1, 3, 3), Color("193539"))
			map.fill_rect(Rect2i(x - 2, y + 3, 5, 1), Color("142e33"))
			map.set_pixel(x - 1, y + 2, Color("466059"))
	for center in [Vector2i(132, 47), Vector2i(243, 101), Vector2i(364, 153), Vector2i(20, 13)]:
		for k in 11:
			var x: int = center.x + rng.randi_range(-8, 8) * 2
			var y: int = center.y + rng.randi_range(-4, 4) * 2
			map.fill_rect(Rect2i(x, y, rng.randi_range(3, 6), 3), Color("465454"))
			map.fill_rect(Rect2i(x, y + 2, 4, 2), Color("192f34"))
	return ImageTexture.create_from_image(map)
