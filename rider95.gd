extends RefCounted

# Native-pixel cabin masks for 3 routes x 10 tiers. Bounding box, glass,
# jacket, trousers, then optional rear silhouette to remove from the window.
const SEATS=[
 [[149, 0, 209, 61], "", [117, 116, 126, 79, 150, 43, 170, 42, 182, 85, 207, 87, 207, 106, 173, 105, 167, 122], [115, 118, 160, 121, 201, 138, 201, 159, 178, 202, 151, 202, 168, 158, 126, 149, 115, 138], []],
 [[181, 0, 242, 61], "", [148, 113, 159, 75, 185, 44, 206, 44, 220, 82, 252, 83, 250, 103, 204, 102, 198, 122], [149, 116, 190, 119, 231, 134, 235, 150, 221, 200, 198, 202, 204, 154, 175, 149, 150, 137], []],
 [[127, 14, 186, 71], "", [118, 125, 117, 77, 135, 55, 152, 54, 168, 90, 195, 90, 194, 109, 160, 110, 158, 126], [127, 125, 177, 125, 203, 132, 204, 188, 178, 192, 179, 155, 139, 150, 127, 142], []],
 [[435, 44, 475, 86], "", [432, 108, 439, 82, 453, 78, 469, 104, 482, 104, 482, 108], [], []],
 [[343, 19, 381, 56], "", [340, 68, 346, 53, 357, 50, 376, 65, 386, 65, 386, 68], [], []],
 [[363, 55, 401, 91], "", [360, 103, 366, 88, 377, 85, 396, 100, 406, 100, 406, 103], [], []],
 [[434, 58, 469, 94], "14242b", [431, 106, 437, 91, 449, 88, 464, 103, 475, 103, 475, 106], [], []],
 [[450, 78, 485, 114], "15242d", [447, 126, 453, 111, 465, 108, 480, 123, 490, 123, 490, 126], [], []],
 [[432, 114, 463, 144], "141124", [428, 153, 435, 141, 446, 137, 458, 150, 469, 150, 469, 153], [], []],
 [[451, 102, 484, 133], "171429", [448, 141, 454, 130, 466, 126, 479, 138, 490, 138, 490, 141], [], []],
 [[205, 0, 266, 59], "", [199, 116, 197, 100, 186, 93, 191, 61, 211, 41, 229, 45, 239, 81, 266, 81, 264, 100, 235, 99, 235, 115], [200, 117, 237, 116, 266, 126, 271, 143, 249, 185, 230, 186, 241, 145, 202, 140], []],
 [[245, 24, 302, 83], "", [238, 133, 239, 90, 246, 67, 265, 66, 279, 108, 313, 108, 312, 127, 271, 126, 272, 138], [239, 137, 277, 137, 308, 147, 307, 161, 289, 201, 269, 201, 278, 163, 248, 161, 238, 156], []],
 [[222, 74, 274, 122], "", [218, 145, 218, 123, 227, 110, 244, 110, 255, 135, 279, 139, 277, 145], [], []],
 [[584, 106, 625, 149], "", [580, 173, 588, 145, 602, 141, 619, 169, 631, 169, 631, 173], [], [575, 113, 587, 108, 589, 149, 575, 149]],
 [[416, 153, 456, 189], "116b4f", [413, 200, 419, 186, 429, 184, 451, 198, 460, 198, 460, 200], [], []],
 [[474, 134, 517, 171], "136a52", [471, 185, 477, 169, 488, 166, 512, 182, 522, 182, 522, 185], [], []],
 [[488, 126, 529, 167], "056439", [486, 184, 491, 165, 502, 162, 525, 181, 534, 181, 534, 184], [], []],
 [[537, 154, 577, 191], "036c42", [534, 205, 540, 188, 552, 185, 572, 202, 582, 202, 582, 205], [], []],
 [[582, 208, 615, 244], "075235", [578, 257, 585, 241, 596, 238, 610, 254, 620, 254, 620, 257], [], []],
 [[553, 205, 583, 237], "0b4241", [549, 247, 556, 233, 567, 230, 578, 244, 589, 244, 589, 247], [], [608, 204, 629, 205, 638, 217, 628, 235, 607, 231]],
 [[153, 1, 215, 60], "", [118, 114, 130, 72, 152, 43, 174, 43, 185, 82, 204, 83, 202, 102, 169, 100, 162, 116], [118, 114, 165, 116, 197, 137, 198, 149, 167, 203, 144, 202, 165, 154, 124, 144, 118, 133], []],
 [[153, 0, 214, 60], "", [119, 118, 131, 73, 151, 42, 172, 44, 185, 82, 203, 87, 201, 102, 175, 102, 171, 119], [120, 117, 166, 118, 201, 138, 201, 157, 176, 200, 150, 201, 169, 154, 125, 145, 120, 138], []],
 [[187, 12, 240, 61], "", [178, 100, 174, 69, 188, 48, 204, 53, 223, 78, 250, 77, 248, 92, 215, 98, 215, 107], [209, 106, 244, 108, 253, 116, 228, 113], []],
 [[395, 26, 434, 65], "", [391, 72, 399, 61, 413, 58, 428, 68, 440, 68, 440, 72], [], [386, 33, 398, 28, 400, 65, 386, 65]],
 [[304, 18, 346, 57], "", [301, 62, 307, 54, 318, 51, 341, 59, 351, 59, 351, 62], [], []],
 [[351, 30, 391, 70], "", [348, 74, 354, 67, 365, 64, 386, 71, 396, 71, 396, 74], [], []],
 [[389, 35, 429, 72], "0d302b", [386, 74, 392, 69, 403, 66, 425, 71, 435, 71, 435, 74], [], []],
 [[408, 60, 451, 97], "092b26", [405, 102, 411, 94, 423, 91, 446, 99, 457, 99, 457, 102], [], []],
 [[408, 124, 449, 159], "0b2d28", [404, 162, 411, 156, 422, 153, 444, 159, 454, 159, 454, 162], [], []],
 [[416, 137, 459, 176], "092e29", [413, 182, 419, 173, 431, 170, 454, 179, 464, 179, 464, 182], [], []]
]
const COATS=["89432b","384d70","526038","ec6a20","392f39","e6dcc8","983336","bc956d","148b99","e69e13"]
const PANTS=["45597a","aa8051","302d37","a54930","555934","d1cabc","394460","693853","656270","c08414"]
var cached={}
var poses97={}
var active97=-1
var pose_car98=-1
var fabric97
var identity=[]
var pieces=[]

func pixels(tex):
 var im=preload("res://scenery.gd").source_png(tex.get_meta("check_source97")) if tex.has_meta("check_source97") else tex.get_image()
 if im.is_compressed():im.decompress()
 if im.has_mipmaps():im.clear_mipmaps()
 if im.get_format()!=Image.FORMAT_RGBA8:im.convert(Image.FORMAT_RGBA8)
 return im

func prepare(profiles,look):
 if identity==look:return
 cached.clear()
 poses97.clear()
 fabric97=null
 identity=look.duplicate()
 pieces.clear()
 for i in 5:
  var src=profiles.BOXES[i][look[0]*10+look[i+1]]
  var sheet=pixels(profiles.art[i])
  pieces.append(sheet.get_region(Rect2i(src[0],src[1],src[2],src[3])))

func sample_at(idx,u,v):
 if u<0 or u>=1 or v<0 or v>=1:return Color.TRANSPARENT
 var img=pieces[idx]
 return img.get_pixel(int(u*img.get_width()),int(v*img.get_height()))

func fabric(img,poly,layer):
 if poly.is_empty():return
 var path=PackedVector2Array()
 for i in range(0,poly.size(),2):path.append(Vector2(poly[i],poly[i+1]))
 var bounds=Rect2(path[0],Vector2.ZERO)
 for pt in path:bounds=bounds.expand(pt)
 var tint=Color((COATS if layer==3 else PANTS)[identity[layer+1]])
 for y in range(maxi(0,int(bounds.position.y)),mini(img.get_height(),int(bounds.end.y))):
  for x in range(maxi(0,int(bounds.position.x)),mini(img.get_width(),int(bounds.end.x))):
   var at=Vector2(x,y)
   if not Geometry2D.is_point_in_polygon(at,path):continue
   var old=img.get_pixel(x,y)
   if old.a<0.1:continue
   var uv=(at-bounds.position)/bounds.size
   var tex=sample_at(layer,0.21+0.53*uv.x,0.08+uv.y*0.64)
   var dyed=tint.lerp(tex,0.46*tex.a)
   var val=clampf(old.v*1.58,0.10,1.28)
   var result=Color(dyed.r*val,dyed.g*val,dyed.b*val,old.a)
   if old.v<0.16:result=old
   img.set_pixel(x,y,result)

func clear_extra(img,poly,glass):
 if poly.is_empty():return
 var path=PackedVector2Array()
 for i in range(0,poly.size(),2):path.append(Vector2(poly[i],poly[i+1]))
 var bounds=Rect2(path[0],Vector2.ZERO)
 for pt in path:bounds=bounds.expand(pt)
 for y in range(int(bounds.position.y),int(bounds.end.y)):
  for x in range(int(bounds.position.x),int(bounds.end.x)):
   if Geometry2D.is_point_in_polygon(Vector2(x,y),path):img.set_pixel(x,y,glass)

func pose97(g,brake):
 if g.reduced:return 0
 var cycle=fposmod(g.t+g.s.k*0.67,5.93)
 var tired=g.s.journey.food<25 or g.s.journey.sick!=0
 if brake>0.65 or g.hit>0.08:return 2
 if tired and fposmod(g.t,9.4)<1.1:return 3
 if not g.combat() and not g.moving() and cycle>2 and cycle<3.12:return 2
 if cycle<0.13 or (cycle>3.76 and cycle<3.87):return 1
 return 0

func texture(profiles,base,index,look,pose=0):
 prepare(profiles,look)
 if pose==0 and cached.has(index):return cached[index]
 # Drawing a static next-level preview must not free the live driver's pose
 # while its draw command is still waiting for the renderer.
 if pose!=0 and pose_car98!=index:
  poses97.clear()
  pose_car98=index
 if active97!=index:
  active97=index
  fabric97=null
 if poses97.has(pose):return poses97[pose]
 var seat=SEATS[index]
 var bounds=seat[0]
 var glass=Color.TRANSPARENT if seat[1]=="" else Color(seat[1])
 var w=bounds[2]-bounds[0]
 var h=bounds[3]-bounds[1]
 if fabric97==null:
  fabric97=pixels(base)
  clear_extra(fabric97,seat[4],glass)
  fabric(fabric97,seat[2],3)
  fabric(fabric97,seat[3],4)
 var img=fabric97.duplicate()
 var collar=Color(COATS[look[4]]).darkened(0.24)
 var jaw=clampf(pieces[1].get_width()/float(pieces[1].get_height()),0.82,1.06)
 var neck=sample_at(1,0.46,0.7).darkened(0.32)
 var back=sample_at(0,0.32,0.32).darkened(0.30)
 for y in range(maxi(0,bounds[1]),mini(img.get_height(),bounds[3])):
  for x in range(maxi(0,bounds[0]),mini(img.get_width(),bounds[2])):
   var u=(x-bounds[0]+0.5)/w
   var v=(y-bounds[1]+0.5)/h
   if pose==2:
    u-=0.085*(1-v)
    v-=0.07*u
   elif pose==3:
    u+=0.046*(1-v)
    v-=0.076
   var col=glass
   var edge=Vector2((u-0.5)*1.92,(v-0.46)*1.9).length()
   if edge>1.0 and v<0.45:
    col=img.get_pixel(x,y)
   elif glass.a>0:
    var right=img.get_pixel(mini(img.get_width()-1,bounds[2]+1),y)
    if right.a>0.85 and right.v<0.52 and right.b>right.r*0.79:
     col=glass.lerp(right,clampf(u*1.6-0.6,0,1))
    col=col.darkened(0.21*(1-u))
   if u>0.26 and u<0.59 and v>0.62:col=neck
   var seam=0.73+0.27*u+0.09*absf(u-0.24)
   if u<0.60 and v>=seam:
    var fold=sample_at(3,0.29+u*0.58,(v-seam)*0.70+0.055)
    col=collar.lerp(fold,fold.a*0.78).darkened(0.5 if v<seam+0.038 else (0.16 if u>0.36 else 0.0))
   if u>0.12 and u<0.54 and v>0.35 and v<0.74:col=back
   var fu=(u-0.57)/(0.79+0.14*(jaw-0.92))+0.5
   var fv=(v-0.145)/0.82
   var face=sample_at(1,fu,fv)
   if fu>0.78 and fv>0.39 and fv<0.74:
    if fu<0.885 or (fv>0.585 and fv<0.63 and fu<0.935):
     face=sample_at(1,0.72,fv)
     if fu>0.853:face=face.darkened(0.52)
    else:face=Color.TRANSPARENT
   if face.a>0.5 and fv<0.89:col=face
   if v<0.66:
    var eye=sample_at(2,(u-0.53)/0.52,(v-0.437)/0.35)
    if pose==1 or pose==3:
     if u>0.54 and u<0.75 and absf(v-0.554-(u-0.64)*0.16)<0.028:col=Color("321f2a")
    elif u<0.78 and eye.a>0.45:col=eye
   else:
    var lip=sample_at(2,0.5+(u-0.763)/0.51,0.69+(v-0.66)/0.30)
    if pose==3:
     if Vector2((u-0.731)/0.066,(v-0.726)/0.059).length()<1:col=Color("5c2c31")
    elif lip.a>0.5 and u<0.81 and v<0.795:col=lip
   var wig=sample_at(0,u,v/0.80)
   if wig.a>0.5 and (v<0.432 or u<0.46):col=wig
   if col.a>0.45 and edge<1.0:
    col.a=1.0
    if glass.a>0:col=col.lerp(glass,0.08)
   img.set_pixel(x,y,col)
 img.generate_mipmaps()
 var tex=ImageTexture.create_from_image(img)
 if pose==0:cached[index]=tex
 else:poses97[pose]=tex
 return tex
