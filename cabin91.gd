extends RefCounted
# Textures are shared between the in-world vehicle, radio, cabin and workshop.
var images={}
func init(loader):
 for sheet in ["plates","machines","wheat","wrench","friends","pups","cargo"]:
  var family=[]
  for i in (5 if sheet in ["wheat","wrench"] else 6):
   family.append(loader.load_art("series/cabin/"+sheet+str(i)))
  images[sheet]=family
 for scene in ["sunset","aurora","garage","radio"]:
  images[scene]=loader.load_art("series/cabin/"+scene)
func picture(node,group,index,r,ground=false,tint=Color.WHITE):
 var tex=images[group][index]
 var size=tex.get_size()
 size=(size*minf(r.size.x/size.x,r.size.y/size.y)).round()
 var at=r.position+(r.size-size)*Vector2(0.5,1.0 if ground else 0.5)
 node.draw_texture_rect(tex,Rect2(at.round(),size),false,tint)
func panorama(node,key,r,bias=Vector2(0.5,0.5)):
 var tex=images[key]
 var sz=tex.get_size()
 var crop=r.size/maxf(r.size.x/sz.x,r.size.y/sz.y)
 node.draw_texture_rect_region(tex,r,Rect2((sz-crop)*bias,crop))

