class_name CreaturePreview
extends Control
## Мини-превью существа прямо внутри UI-карточек (использует тот же процедурный меш).

var _mi: MeshInstance2D
var _sp_id: String = ""

func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mi = MeshInstance2D.new()
	add_child(_mi)
	resized.connect(_layout)
	if _sp_id != "":
		set_species(_sp_id)

func set_species(id: String) -> void:
	_sp_id = id
	if _mi == null:
		return
	var sp: Dictionary = DB.get_sp(id)
	var info := CreatureArt.get_art(sp)
	_mi.mesh = info.mesh
	_mi.material = CreatureArt.get_material(sp, false)
	_layout()

func _layout() -> void:
	if _mi == null or _sp_id == "":
		return
	var sp: Dictionary = DB.get_sp(_sp_id)
	var plan: String = sp.art.plan
	var w: float = maxf(size.x, 60.0)
	var h: float = maxf(size.y, 40.0)
	_mi.position = Vector2(w * 0.5, h * 0.52)
	var sc: float = minf(w / 128.0, h / 78.0)
	if plan in ["jelly", "crab", "seahorse"]:
		sc *= 0.65
		if plan == "jelly":
			_mi.position.y = h * 0.34
		elif plan == "crab":
			_mi.position.y = h * 0.72
	elif sp.art.get("sword", 0.0) > 0.0 or sp.art.get("tusk", false):
		sc *= 0.76
		_mi.position.x = w * 0.42
	elif plan == "squid":
		sc *= 0.78
		_mi.position.x = w * 0.56
	_mi.scale = Vector2(sc, sc)
