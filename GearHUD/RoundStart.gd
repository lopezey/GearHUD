extends Node2D
# A visual-only intro on the stage. No input capture or match timers.
var _duel = Node2D.new()
var _rock = Node2D.new()
var _elapsed = 0.0

const BONE="f4f1e8"
const INK="0b0c10"
const GOLD="ffd415"
const RED="c4182a"
func _strip(root,x,y,w,h,k,color):
	var n=Polygon2D.new()
	n.polygon=PoolVector2Array([Vector2(x+k,y),Vector2(x+w,y),Vector2(x+w-k,y+h),Vector2(x,y+h)])
	n.color=Color(color)
	root.add_child(n)

func _word(root,caption,size,x,y,color,outline=1):
	var l=Label.new()
	var f=DynamicFont.new()
	f.font_data=load("res://ui/PixeloidSans-Bold.ttf")
	f.size=size
	f.outline_size=outline
	f.outline_color=Color("07080a")
	l.add_font_override("font",f)
	l.add_color_override("font_color",Color(color))
	l.text=caption
	l.mouse_filter=Control.MOUSE_FILTER_IGNORE
	root.add_child(l)
	l.rect_position=Vector2(x,y)-(l.rect_size/2).floor()
	return l


func _ready() -> void:
	name = "GearRoundStart"
	z_index = -5
	add_child(_duel)
	add_child(_rock)
	_strip(_duel,137,126,365,5,12,RED)
	_strip(_duel,168,134,303,2,6,GOLD)
	_strip(_duel,199,98,242,65,22,INK)
	_strip(_duel,352,84,80,91,30,RED)
	_strip(_duel,430,84,9,91,30,GOLD)
	_word(_duel,"DUEL",54,261,129,BONE,2)
	_word(_duel,"1",90,387,128,BONE,3)
	_strip(_rock,49,155,544,7,30,RED)
	_strip(_rock,97,165,435,3,15,GOLD)
	for sign_ in [-1,1]:
		var l=_word(_rock,"LET'S ROCK!",81,320+sign_*3,128,BONE,3)
		var mat=ShaderMaterial.new()
		mat.shader=load("res://GearHUD/cut.gdshader")
		mat.set_shader_param("side",float(sign_))
		mat.set_shader_param("slope",0.10)
		mat.set_shader_param("gap",3.0)
		mat.set_shader_param("start",l.rect_size.y*0.5+l.rect_size.x*0.05)
		l.material=mat
	_rock.visible = false
	_process(0.0)


func _process(delta: float) -> void:
	_elapsed += delta
	global_transform = get_viewport().canvas_transform.affine_inverse()
	_duel.visible = _elapsed < 0.55
	_rock.visible = not _duel.visible
	if _duel.visible:
		var t = min(1.0, _elapsed / 0.12)
		_duel.position.x = -round(170 * pow(1.0 - t, 3))
		_duel.modulate.a = min(1.0, t * 3.0)
	else:
		var t = min(1.0, (_elapsed - 0.55) / 0.10)
		var zoom = 1.0 + 0.32 * pow(1.0 - t, 2)
		_rock.scale = Vector2.ONE * zoom
		_rock.position = Vector2(320,128) * (1.0 - zoom)
		_rock.modulate.a = clamp((1.27 - _elapsed) / 0.15, 0.0, 1.0)
	if _elapsed >= 1.27:
		queue_free()
