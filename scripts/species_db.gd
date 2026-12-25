extends Node
## База всех существ: характеристики, среда обитания, древо эволюции и параметры внешнего вида.
## Биомы: 0 пресное, 1 болото, 2 эстуарий, 3 риф, 4 ламинария, 5 океан, 6 впадина, 7 льды

const F := 0
const SW := 1
const E := 2
const R := 3
const K := 4
const O := 5
const T := 6
const A := 7

const TIER_XP := [0, 45, 130, 320, 750, 1700, 3800, 9000]
const TIER_NAMES := ["", "Личинка", "Малыш", "Охотник", "Хищник", "Гроза глубин", "Гигант", "Легенда"]

const ABILITIES := {
	"": "Нет особой способности",
	"dash": "Рывок: мощное ускорение, удар таранит добычу (Q)",
	"ink": "Чернила: облако чернил, хищники теряют тебя из виду (Q)",
	"camo": "Маскировка: становишься почти невидимым на 6 сек (Q)",
	"inflate": "Раздувание: становишься шаром с шипами, тебя нельзя проглотить (Q)",
	"shock": "Электроразряд: бьёт током всех вокруг (Q)",
	"power_bite": "Смертельный захват: следующий укус наносит x3 урона (Q)",
	"shell": "Панцирь: прячешься, урон снижен на 85% (Q)",
	"sonar": "Эхолокация: показывает всех существ вокруг (Q)",
	"lure": "Приманка: светящаяся удочка притягивает мелких рыб (Q)",
	"fear": "Рёв: все слабые существа вокруг в ужасе и оцепенении (Q)",
	"frenzy": "Ярость: скорость и урон выше на 5 сек (Q)",
	"krakenfear": "Тьма бездны: чернила + ужас для всех вокруг (Q)",
}

var S := {}
var evo_order: Array = []

func _ready() -> void:
	_define()
	for id in S:
		var s: Dictionary = S[id]
		s["id"] = id
		_defaults(s)
	_calibrate_realism()
	for id in S:
		var s: Dictionary = S[id]
		if s.tier > 0:
			evo_order.append(id)
	evo_order.sort_custom(func(a, b): return S[a].tier < S[b].tier if S[a].tier != S[b].tier else S[a].size < S[b].size)

func _defaults(s: Dictionary) -> void:
	var d := {"tier": 0, "parents": [], "fresh": false, "salt": true, "cold": false, "maxd": 1200.0,
		"air": 0.0, "diet": "carn", "ability": "", "biomes": {}, "depth": [30.0, 750.0], "school": 0,
		"aggr": 0.3, "npc": true, "bottom": false, "glow": Color(0, 0, 0, 0), "desc": "", "jelly": false,
		"upright": false, "sting": 0.0, "hp": 10.0, "bite": 2.0, "speed": 100.0, "size": 20.0,
		"real_m": 0.5, "behavior": "pelagic", "bleed": 0.0}
	for k in d:
		if not s.has(k):
			s[k] = d[k]

## Приближаем размеры, стайность, глубины и поведение к реальной биологии!
func _calibrate_realism() -> void:
	# Реальные длины видов в метрах (1 м = 30 px, с читаемым минимумом 6.5 px для микроорганизмов)
	var real_lengths := {
		"larva": 0.04, "krill": 0.06, "fry": 0.07, "shrimp": 0.09, "tadpole": 0.08,
		"stickleback": 0.10, "clownfish": 0.11, "minnow": 0.12, "hatchetfish": 0.10,
		"lanternfish": 0.14, "seahorse": 0.16, "sardine": 0.22, "amphipod": 0.28,
		"snailfish": 0.25, "crab": 0.24, "frog": 0.18, "koi": 0.35, "tang": 0.30,
		"angelfish": 0.35, "piranha": 0.32, "perch": 0.38, "puffer": 0.45,
		"mackerel": 0.48, "cuttlefish": 0.55, "icefish": 0.55, "moon_jelly": 0.40,
		"jelly": 0.65, "arctic_char": 0.72, "parrotfish": 0.85, "cod": 1.05,
		"vampire_squid": 0.45, "dumbo": 0.55, "carp": 0.95, "penguin": 0.95,
		"angler": 1.05, "eel": 1.15, "pike": 1.35, "barracuda": 1.65,
		"octopus": 1.50, "turtle": 1.40, "squid": 1.55, "moray": 1.90,
		"gulper": 1.75, "electric_eel": 2.10, "grouper": 2.20, "catfish": 2.40,
		"gar": 2.50, "caiman": 2.60, "seal": 2.40, "polar_bear": 2.60,
		"reef_shark": 2.40, "arapaima": 2.90, "dolphin": 3.00, "tuna": 3.10,
		"sunfish": 3.00, "sturgeon": 3.60, "swordfish": 4.20, "hammerhead": 4.60,
		"beluga": 4.80, "narwhal": 5.00, "manta": 5.80, "saltcroc": 6.00,
		"greenland_shark": 6.20, "great_white": 6.40, "orca": 8.60, "oarfish": 9.50,
		"giant_squid": 12.50, "humpback": 15.50, "bowhead": 18.00, "sperm_whale": 19.00,
		"megalodon": 19.50, "mosasaur": 18.50, "kraken": 24.00, "blue_whale": 30.00
	}
	# Крупные реалистичные косяки и стаи
	var schools := {
		"krill": 28, "sardine": 26, "minnow": 20, "lanternfish": 20, "mackerel": 18,
		"piranha": 14, "fry": 12, "tadpole": 12, "cod": 12, "tang": 12,
		"hatchetfish": 12, "amphipod": 10, "perch": 8, "stickleback": 10, "tuna": 8,
		"arctic_char": 8, "icefish": 8, "penguin": 7, "squid": 7, "dolphin": 6,
		"clownfish": 5, "snailfish": 5, "narwhal": 5, "beluga": 4, "orca": 4,
		"hammerhead": 4, "carp": 5, "koi": 5, "moon_jelly": 6
	}
	var ambush_ids := ["pike", "catfish", "caiman", "saltcroc", "moray", "angler", "grouper", "gar", "gulper", "octopus", "cuttlefish"]
	var pack_ids := ["piranha", "orca", "dolphin", "reef_shark", "hammerhead", "barracuda", "tuna", "squid"]
	var reef_ids := ["clownfish", "tang", "angelfish", "parrotfish", "puffer", "seahorse", "moray", "crab"]
	var bleed_rates := {
		"piranha": 0.45, "pike": 0.35, "barracuda": 0.50, "moray": 0.55,
		"caiman": 0.55, "saltcroc": 0.70, "reef_shark": 0.55, "hammerhead": 0.50,
		"great_white": 0.80, "greenland_shark": 0.60, "orca": 0.70,
		"megalodon": 0.90, "mosasaur": 0.85, "swordfish": 0.60, "narwhal": 0.55,
		"polar_bear": 0.65, "sperm_whale": 0.45, "kraken": 0.60
	}

	for id in S:
		var s: Dictionary = S[id]
		var rm: float = float(real_lengths.get(id, float(s.size) / 30.0))
		s["real_m"] = rm
		# Плавное приближение к реальной шкале 30 px/м (мелочь не меньше 6.5 px, гиганты до 900 px)
		var px_sz: float = maxf(6.5, rm * Biomes.PX_PER_M)
		if rm < 0.45:
			# Лёгкая компенсация для самых мелких (0.04..0.45 м), чтобы глаза и детали оставались читаемыми
			px_sz = maxf(6.5, pow(rm / 0.45, 0.72) * (0.45 * Biomes.PX_PER_M))
		s["size"] = px_sz

		if schools.has(id):
			s["school"] = int(schools[id])
		if bleed_rates.has(id):
			s["bleed"] = float(bleed_rates[id])

		# Поведенческий архетип
		if s.jelly:
			s["behavior"] = "jelly"
		elif s.bottom:
			s["behavior"] = "bottom"
		elif s.diet == "filter":
			s["behavior"] = "filter"
		elif id in ambush_ids:
			s["behavior"] = "ambush"
		elif id in pack_ids:
			s["behavior"] = "pack"
		elif id in reef_ids:
			s["behavior"] = "reef"
		elif int(s.school) >= 8:
			s["behavior"] = "school"
		else:
			s["behavior"] = "pelagic"

		# Масштабируем глубины под новую 15.5-километровую Марианскую впадину
		if float(s.maxd) >= 10000.0:
			s["maxd"] = 16200.0
		elif float(s.maxd) >= 3000.0:
			s["maxd"] = float(s.maxd) * 1.28
		else:
			s["maxd"] = float(s.maxd) * 1.18
		if float(s.depth[1]) >= 8000.0:
			s["depth"] = [float(s.depth[0]) * 1.2, 15450.0]
		elif float(s.depth[1]) >= 2000.0:
			s["depth"] = [float(s.depth[0]) * 1.2, float(s.depth[1]) * 1.28]
		if float(s.depth[1]) + 600.0 > float(s.maxd):
			s["maxd"] = float(s.depth[1]) + 600.0

		if s.tier == 0:
			if rm >= 12.0: s["display_tier"] = 6
			elif rm >= 3.5: s["display_tier"] = 5
			elif rm >= 1.3: s["display_tier"] = 4
			elif rm >= 0.5: s["display_tier"] = 3
			elif rm >= 0.2: s["display_tier"] = 2
			else: s["display_tier"] = 1
		else:
			s["display_tier"] = s.tier

		if s.desc == "":
			var diet_txt: String = {"herb": "Травоядный и планктонный житель", "omni": "Всеядный обитатель",
				"carn": "Хищный обитатель", "filter": "Мирный фильтратор планктона"}.get(s.diet, "Обитатель")
			s.desc = "%s (%s)." % [diet_txt, habitat_text(s)]

static func format_length(meters: float) -> String:
	if meters < 1.0:
		return "%d\u00A0см" % int(round(meters * 100.0))
	return "%.1f\u00A0м" % meters

func get_sp(id: String) -> Dictionary:
	return S[id]

func all_ids_sorted() -> Array:
	var ids := S.keys()
	ids.sort_custom(func(a, b):
		var ta: int = S[a].display_tier
		var tb: int = S[b].display_tier
		if ta != tb:
			return ta < tb
		return S[a].size < S[b].size)
	return ids

func primary_biome(id: String) -> int:
	var s: Dictionary = S[id]
	var best_b := Biomes.FRESH if s.fresh else Biomes.OPEN
	var best_w := -1.0
	for b in s.biomes:
		if float(s.biomes[b]) > best_w:
			best_w = float(s.biomes[b])
			best_b = int(b)
	return best_b

func children_of(id: String) -> Array:
	var out := []
	for k in evo_order:
		if id in S[k].parents:
			out.append(k)
	return out

func evolve_xp(id: String) -> float:
	var t: int = S[id].tier if S[id].tier > 0 else S[id].display_tier
	return TIER_XP[min(t, TIER_XP.size() - 1)]

func habitat_text(s: Dictionary) -> String:
	var parts := []
	if s.fresh and s.salt:
		parts.append("пресная и солёная вода")
	elif s.fresh:
		parts.append("пресная вода")
	else:
		parts.append("солёная вода")
	if s.cold:
		parts.append("холод")
	parts.append("глубина до %d\u00A0м" % int(s.maxd * Biomes.DEPTH_TO_M))
	if s.air > 0.0:
		parts.append("дышит воздухом")
	return ", ".join(parts)

func _define() -> void:
	# ====================================================== ИГРОВЫЕ: ТИР 1
	S["fry"] = {"name": "Малёк", "tier": 1, "size": 12.0, "speed": 95.0, "hp": 10.0, "bite": 2.0,
		"fresh": true, "salt": false, "maxd": 900.0, "diet": "omni", "biomes": {F: 3, SW: 2},
		"depth": [20.0, 500.0], "school": 6, "aggr": 0.0,
		"desc": "Крошечная рыбка, только что вылупившаяся из икринки. Ешь планктон и личинки, расти и не попадайся хищникам!",
		"art": {"plan": "fry", "c1": Color("c9d8c0"), "c2": Color("f2e6c4"), "c3": Color("e8f0e8"), "eye": 8.0}}
	# ====================================================== ТИР 2
	S["stickleback"] = {"name": "Колюшка", "tier": 2, "parents": ["fry"], "size": 22.0, "speed": 140.0, "hp": 22.0, "bite": 4.0,
		"fresh": true, "salt": true, "maxd": 700.0, "diet": "omni", "biomes": {F: 2, SW: 1, E: 3, R: 1},
		"depth": [20.0, 400.0], "school": 5, "aggr": 0.2,
		"desc": "Маленькая, но отважная рыбка с шипами на спине. Живёт и в пресной, и в солёной воде — твой путь в океан!",
		"art": {"plan": "fish", "h": 0.22, "c1": Color("5f7a3a"), "c2": Color("d8dcc8"), "c3": Color("8fa06a"),
			"dorsal": "spikes", "throat": Color("d0402a"), "eye": 6.0, "pattern": "none"}}
	S["perch"] = {"name": "Окунь", "tier": 2, "parents": ["fry"], "size": 30.0, "speed": 135.0, "hp": 35.0, "bite": 6.0,
		"fresh": true, "salt": false, "maxd": 1000.0, "diet": "carn", "biomes": {F: 4, SW: 1},
		"depth": [40.0, 800.0], "school": 4, "aggr": 0.5,
		"desc": "Полосатый пресноводный хищник. Крепкий и прожорливый — хороший старт для охотника.",
		"art": {"plan": "fish", "h": 0.30, "c1": Color("5e7d2c"), "c2": Color("e6dd9a"), "c3": Color("e8682a"),
			"dorsal": "double", "pattern": "stripes", "pc": Color("2c3a18"), "eye": 5.0, "ec": Color("f0c020")}}
	S["piranha"] = {"name": "Пиранья", "tier": 2, "parents": ["fry"], "size": 26.0, "speed": 150.0, "hp": 26.0, "bite": 10.0,
		"fresh": true, "salt": false, "maxd": 500.0, "diet": "carn", "biomes": {SW: 4, F: 1},
		"depth": [30.0, 400.0], "school": 7, "aggr": 0.9,
		"desc": "Острые как бритва зубы! Слабая поодиночке, но кусает очень больно.",
		"art": {"plan": "fish", "h": 0.44, "np": 0.45, "c1": Color("6d7a80"), "c2": Color("d8402e"), "c3": Color("8a5050"),
			"mouth": "teeth", "eye": 5.0, "ec": Color("e03020"), "pattern": "spots", "pc": Color("c0ccd0")}}
	# ====================================================== ТИР 3
	S["pike"] = {"name": "Щука", "tier": 3, "parents": ["perch"], "size": 70.0, "speed": 210.0, "hp": 75.0, "bite": 15.0,
		"fresh": true, "salt": false, "maxd": 1000.0, "diet": "carn", "ability": "dash", "biomes": {F: 3, SW: 2},
		"depth": [40.0, 700.0], "aggr": 0.8,
		"desc": "Пресноводная торпеда. Подкарауливает добычу в зарослях и бросается молниеносным рывком.",
		"art": {"plan": "fish", "h": 0.14, "np": 0.85, "c1": Color("4a6a2a"), "c2": Color("e0e4b0"), "c3": Color("a07a3a"),
			"dorsal": "single", "dx": -18.0, "dw": 14.0, "pattern": "spots", "pc": Color("c8d890"), "eye": 3.0, "mouth": "big", "tail": "fork"}}
	S["catfish"] = {"name": "Сом", "tier": 3, "parents": ["perch", "piranha"], "size": 80.0, "speed": 120.0, "hp": 130.0, "bite": 13.0,
		"fresh": true, "salt": false, "maxd": 1200.0, "diet": "omni", "biomes": {F: 2, SW: 3},
		"depth": [100.0, 1000.0], "aggr": 0.5, "bottom_pref": true,
		"desc": "Усатый великан илистого дна. Очень живучий, ест всё подряд.",
		"art": {"plan": "fish", "h": 0.18, "np": 0.35, "c1": Color("3a3a2e"), "c2": Color("bfb89a"), "c3": Color("2e2e26"),
			"dorsal": "small", "dx": 18.0, "tail": "round", "barbels": 40.0, "eye": 2.5, "pattern": "mottle", "pc": Color("26261c"), "anal_long": true}}
	S["eel"] = {"name": "Угорь", "tier": 3, "parents": ["stickleback"], "size": 70.0, "speed": 160.0, "hp": 55.0, "bite": 10.0,
		"fresh": true, "salt": true, "maxd": 2500.0, "diet": "carn", "biomes": {SW: 1, E: 3, R: 1, F: 1},
		"depth": [50.0, 1500.0], "aggr": 0.5,
		"desc": "Змеевидная рыба, путешествующая между реками и океаном. Может нырять глубоко.",
		"art": {"plan": "eel", "h": 0.08, "c1": Color("4a4a2a"), "c2": Color("d8c880"), "c3": Color("5a5a34"), "eye": 3.0}}
	S["mackerel"] = {"name": "Скумбрия", "tier": 3, "parents": ["stickleback"], "size": 45.0, "speed": 230.0, "hp": 40.0, "bite": 8.0,
		"salt": true, "maxd": 600.0, "diet": "carn", "biomes": {R: 2, K: 2, O: 3},
		"depth": [30.0, 500.0], "school": 9, "aggr": 0.4,
		"desc": "Быстрая стайная рыба открытого моря. Скорость — её лучшая защита.",
		"art": {"plan": "fish", "h": 0.20, "np": 0.7, "c1": Color("2a6a7a"), "c2": Color("e8eef0"), "c3": Color("6a8a8a"),
			"pattern": "waves", "pc": Color("12303a"), "tail": "fork", "finlets": true, "dorsal": "double", "eye": 4.0}}
	S["cuttlefish"] = {"name": "Каракатица", "tier": 3, "parents": ["stickleback"], "size": 45.0, "speed": 130.0, "hp": 48.0, "bite": 9.0,
		"salt": true, "maxd": 600.0, "diet": "carn", "ability": "camo", "biomes": {R: 3, K: 1},
		"depth": [40.0, 500.0], "aggr": 0.4,
		"desc": "Мастер маскировки. Умеет менять цвет и исчезать на глазах у хищников.",
		"art": {"plan": "cuttle", "c1": Color("b08a6a"), "c2": Color("f0d8c0"), "c3": Color("e8c8a8")}}
	S["puffer"] = {"name": "Рыба-фугу", "tier": 3, "parents": ["stickleback"], "size": 35.0, "speed": 100.0, "hp": 55.0, "bite": 7.0,
		"salt": true, "maxd": 400.0, "diet": "omni", "ability": "inflate", "biomes": {R: 4},
		"depth": [30.0, 350.0], "aggr": 0.1,
		"desc": "Медлительная, но ядовитая. В опасности раздувается в колючий шар.",
		"art": {"plan": "fish", "h": 0.55, "np": 0.35, "c1": Color("c8a83a"), "c2": Color("f4ecc8"), "c3": Color("d8c060"),
			"tail": "round", "ts": 0.8, "dorsal": "small", "dx": -18.0, "pattern": "spots", "pc": Color("3a3020"), "eye": 6.0, "spines": true}}
	S["cod"] = {"name": "Треска", "tier": 3, "parents": ["stickleback"], "size": 55.0, "speed": 170.0, "hp": 58.0, "bite": 9.0,
		"salt": true, "cold": true, "maxd": 1500.0, "diet": "carn", "biomes": {A: 4, O: 1},
		"depth": [60.0, 1000.0], "school": 6, "aggr": 0.4,
		"desc": "Северная рыба холодных морей. Не боится ледяной воды — путь к арктическим формам.",
		"art": {"plan": "fish", "h": 0.22, "c1": Color("8a7a52"), "c2": Color("e8e2cc"), "c3": Color("9a8a62"),
			"dorsal": "triple", "pattern": "spots", "pc": Color("5a4a2a"), "barbels": 8.0, "tail": "truncate", "eye": 4.0}}
	# ====================================================== ТИР 4
	S["electric_eel"] = {"name": "Электрический угорь", "tier": 4, "parents": ["eel", "catfish"], "size": 150.0, "speed": 150.0, "hp": 140.0, "bite": 16.0,
		"fresh": true, "salt": false, "maxd": 800.0, "diet": "carn", "ability": "shock", "biomes": {SW: 3, F: 1},
		"depth": [60.0, 600.0], "aggr": 0.6,
		"desc": "Живая батарейка болот: разряд до 800 вольт оглушает всех вокруг.",
		"art": {"plan": "eel", "h": 0.08, "c1": Color("3a3424"), "c2": Color("e08a2a"), "c3": Color("5a4a30"), "eye": 2.5, "anal_fin": true}}
	S["caiman"] = {"name": "Кайман", "tier": 4, "parents": ["catfish", "pike"], "size": 160.0, "speed": 170.0, "hp": 220.0, "bite": 32.0,
		"fresh": true, "salt": false, "maxd": 600.0, "air": 90.0, "diet": "carn", "ability": "power_bite", "biomes": {SW: 3, F: 1},
		"depth": [0.0, 300.0], "aggr": 0.8,
		"desc": "Рептилия-засадчик болот. Дышит воздухом — не забывай всплывать!",
		"art": {"plan": "croc", "c1": Color("4a5230"), "c2": Color("c8c090"), "c3": Color("2e3420")}}
	S["sturgeon"] = {"name": "Осётр", "tier": 4, "parents": ["pike", "cod"], "size": 160.0, "speed": 160.0, "hp": 180.0, "bite": 12.0,
		"fresh": true, "salt": true, "cold": true, "maxd": 1200.0, "diet": "omni", "biomes": {F: 1, E: 2, A: 1},
		"depth": [100.0, 1000.0], "aggr": 0.2,
		"desc": "Древняя рыба, ровесница динозавров. Живёт везде: в реках, морях и холодных водах.",
		"art": {"plan": "fish", "h": 0.15, "np": 0.9, "c1": Color("5a5a4e"), "c2": Color("dcd8c8"), "c3": Color("6a6a5a"),
			"tail": "heter", "dorsal": "small", "dx": -20.0, "scutes": true, "barbels": 10.0, "eye": 2.5, "snout": 10.0}}
	S["tuna"] = {"name": "Тунец", "tier": 4, "parents": ["mackerel"], "size": 150.0, "speed": 380.0, "hp": 150.0, "bite": 18.0,
		"salt": true, "maxd": 1200.0, "diet": "carn", "biomes": {O: 3, K: 1},
		"depth": [30.0, 800.0], "school": 5, "aggr": 0.6,
		"desc": "Один из самых быстрых обитателей океана. Неутомимый пловец-марафонец.",
		"art": {"plan": "fish", "h": 0.28, "np": 0.6, "c1": Color("1a2e5a"), "c2": Color("dfe6ee"), "c3": Color("2a3e6a"),
			"tail": "lunate", "dorsal": "double", "finlets": true, "finlet_c": Color("f0d020"), "eye": 3.5, "line": Color("6a8ab0")}}
	S["barracuda"] = {"name": "Барракуда", "tier": 4, "parents": ["mackerel", "eel"], "size": 120.0, "speed": 330.0, "hp": 115.0, "bite": 26.0,
		"salt": true, "maxd": 500.0, "diet": "carn", "ability": "dash", "biomes": {R: 3, K: 2},
		"depth": [20.0, 400.0], "aggr": 0.8,
		"desc": "Морская щука с огромными зубами. Атакует стремительно, как стрела.",
		"art": {"plan": "fish", "h": 0.12, "np": 0.9, "c1": Color("5a6a7a"), "c2": Color("eef2f4"), "c3": Color("4a5a6a"),
			"tail": "fork", "dorsal": "double", "pattern": "bars", "pc": Color("2a3440"), "mouth": "teeth", "eye": 3.0}}
	S["swordfish"] = {"name": "Рыба-меч", "tier": 4, "parents": ["mackerel"], "size": 180.0, "speed": 400.0, "hp": 155.0, "bite": 22.0,
		"salt": true, "maxd": 1500.0, "diet": "carn", "ability": "dash", "biomes": {O: 3},
		"depth": [50.0, 1200.0], "aggr": 0.5,
		"desc": "Вооружена длинным мечом. Рывок с мечом пробивает даже крупную добычу.",
		"art": {"plan": "fish", "h": 0.18, "np": 0.8, "c1": Color("3a3a5a"), "c2": Color("d8dce4"), "c3": Color("4a4a6a"),
			"tail": "lunate", "dorsal": "sail_small", "sword": 45.0, "eye": 3.5}}
	S["octopus"] = {"name": "Осьминог", "tier": 4, "parents": ["cuttlefish"], "size": 90.0, "speed": 150.0, "hp": 105.0, "bite": 16.0,
		"salt": true, "maxd": 2000.0, "diet": "carn", "ability": "ink", "biomes": {R: 2, K: 2},
		"depth": [50.0, 900.0], "aggr": 0.4,
		"desc": "Умнейший обитатель моря с восемью руками. В опасности выпускает чернила.",
		"art": {"plan": "octopus", "c1": Color("c0502e"), "c2": Color("f0a080"), "c3": Color("f8d0b0")}}
	S["squid"] = {"name": "Кальмар", "tier": 4, "parents": ["cuttlefish"], "size": 100.0, "speed": 250.0, "hp": 95.0, "bite": 14.0,
		"salt": true, "maxd": 3000.0, "diet": "carn", "ability": "ink", "biomes": {O: 3, T: 2, K: 1},
		"depth": [100.0, 2000.0], "school": 4, "aggr": 0.5,
		"desc": "Реактивный охотник. Плавает задом наперёд, выстреливая струями воды.",
		"art": {"plan": "squid", "c1": Color("d87a6a"), "c2": Color("f4c0b0"), "c3": Color("b85a4a")}}
	S["turtle"] = {"name": "Морская черепаха", "tier": 4, "parents": ["puffer"], "size": 120.0, "speed": 140.0, "hp": 240.0, "bite": 14.0,
		"salt": true, "maxd": 800.0, "air": 200.0, "diet": "omni", "ability": "shell", "biomes": {R: 3, K: 2, O: 1},
		"depth": [0.0, 500.0], "aggr": 0.1,
		"desc": "Неторопливая путешественница в прочном панцире. Обожает медуз.",
		"art": {"plan": "turtle", "c1": Color("6a5a2a"), "c2": Color("a8a070"), "c3": Color("4a3e1a")}}
	S["moray"] = {"name": "Мурена", "tier": 4, "parents": ["eel"], "size": 130.0, "speed": 180.0, "hp": 145.0, "bite": 28.0,
		"salt": true, "maxd": 400.0, "diet": "carn", "ability": "power_bite", "biomes": {R: 3},
		"depth": [80.0, 400.0], "aggr": 0.7,
		"desc": "Пятнистая хищница рифов с двумя парами челюстей. Хватка смертельна.",
		"art": {"plan": "eel", "h": 0.10, "c1": Color("8a7a2a"), "c2": Color("c8b860"), "c3": Color("8a7a2a"), "pattern": "spots", "pc": Color("2a2410"), "mouth": "teeth", "eye": 3.0}}
	S["angler"] = {"name": "Удильщик", "tier": 4, "parents": ["eel", "cod"], "size": 65.0, "speed": 110.0, "hp": 95.0, "bite": 32.0,
		"salt": true, "maxd": 12600.0, "diet": "carn", "ability": "lure", "biomes": {T: 3, O: 2},
		"depth": [1200.0, 6000.0], "aggr": 0.6, "glow": Color(0.4, 1.0, 0.9, 1.0),
		"desc": "Жуткий житель тьмы со светящейся удочкой. Выдерживает любое давление — даже дно Марианской впадины!",
		"art": {"plan": "fish", "h": 0.5, "np": 0.3, "c1": Color("3a2a26"), "c2": Color("5a4440"), "c3": Color("2a1e1a"),
			"tail": "round", "dorsal": "small", "dx": -15.0, "mouth": "angler", "lure": true, "eye": 2.5}}
	S["penguin"] = {"name": "Пингвин", "tier": 4, "parents": ["cod"], "size": 75.0, "speed": 260.0, "hp": 85.0, "bite": 11.0,
		"salt": true, "cold": true, "maxd": 500.0, "air": 120.0, "diet": "carn", "biomes": {A: 4},
		"depth": [0.0, 400.0], "school": 4, "aggr": 0.4,
		"desc": "Птица, которая «летает» под водой. Ловкий охотник ледяных морей.",
		"art": {"plan": "penguin"}}
	# ====================================================== ТИР 5
	S["great_white"] = {"name": "Белая акула", "tier": 5, "parents": ["tuna", "barracuda"], "size": 320.0, "speed": 400.0, "hp": 470.0, "bite": 65.0,
		"salt": true, "maxd": 1200.0, "diet": "carn", "ability": "frenzy", "biomes": {O: 2, R: 1, K: 2},
		"depth": [30.0, 900.0], "aggr": 0.9,
		"desc": "Самый знаменитый хищник океана. Чует кровь за километры.",
		"art": {"plan": "shark", "h": 0.22, "c1": Color("6a7480"), "c2": Color("f0f2f4"), "c3": Color("5a6470"), "eye": 2.2}}
	S["hammerhead"] = {"name": "Акула-молот", "tier": 5, "parents": ["barracuda", "swordfish"], "size": 280.0, "speed": 380.0, "hp": 400.0, "bite": 52.0,
		"salt": true, "maxd": 1000.0, "diet": "carn", "ability": "sonar", "biomes": {R: 2, O: 2},
		"depth": [30.0, 800.0], "school": 3, "aggr": 0.7,
		"desc": "Голова-молот — это суперчувствительный радар. Видит добычу даже сквозь песок.",
		"art": {"plan": "shark", "h": 0.16, "c1": Color("7a7a6a"), "c2": Color("e8e8e0"), "c3": Color("6a6a5a"), "hammer": true, "eye": 2.0}}
	S["dolphin"] = {"name": "Дельфин", "tier": 5, "parents": ["tuna", "swordfish", "penguin"], "size": 200.0, "speed": 450.0, "hp": 270.0, "bite": 30.0,
		"salt": true, "maxd": 600.0, "air": 240.0, "diet": "carn", "ability": "sonar", "biomes": {O: 3, R: 2, K: 2},
		"depth": [0.0, 400.0], "school": 4, "aggr": 0.4,
		"desc": "Умный и весёлый морской млекопитающий. Использует эхолокацию и выпрыгивает из воды.",
		"art": {"plan": "whale", "h": 0.2, "head": "beak", "dorsal": "curved", "c1": Color("5a6a7e"), "c2": Color("dde4ea"), "flip": 16.0}}
	S["giant_squid"] = {"name": "Гигантский кальмар", "tier": 5, "parents": ["squid", "octopus"], "size": 380.0, "speed": 280.0, "hp": 440.0, "bite": 48.0,
		"salt": true, "cold": true, "maxd": 6000.0, "diet": "carn", "ability": "ink", "biomes": {O: 2, T: 3},
		"depth": [800.0, 4000.0], "aggr": 0.7,
		"desc": "Легендарное чудовище глубин с глазами размером с тарелку.",
		"art": {"plan": "squid", "c1": Color("a8322a"), "c2": Color("e07a6a"), "c3": Color("881e1a"), "giant": true}}
	S["seal"] = {"name": "Тюлень", "tier": 5, "parents": ["penguin", "sturgeon"], "size": 180.0, "speed": 330.0, "hp": 250.0, "bite": 30.0,
		"salt": true, "cold": true, "maxd": 700.0, "air": 300.0, "diet": "carn", "biomes": {A: 4},
		"depth": [0.0, 500.0], "aggr": 0.4,
		"desc": "Гладкий и ловкий охотник Арктики. Ныряет под лёд за рыбой.",
		"art": {"plan": "seal", "c1": Color("7a7a78"), "c2": Color("c8c4bc"), "pc": Color("4a4a48")}}
	S["manta"] = {"name": "Скат-манта", "tier": 5, "parents": ["turtle"], "size": 300.0, "speed": 220.0, "hp": 360.0, "bite": 6.0,
		"salt": true, "maxd": 1200.0, "diet": "filter", "biomes": {R: 1, O: 2},
		"depth": [20.0, 700.0], "aggr": 0.0,
		"desc": "Огромный «подводный ковёр». Мирно процеживает планктон и криль.",
		"art": {"plan": "ray", "c1": Color("1e2630"), "c2": Color("e8ecf0")}}
	S["greenland_shark"] = {"name": "Гренландская акула", "tier": 5, "parents": ["sturgeon", "angler"], "size": 350.0, "speed": 160.0, "hp": 560.0, "bite": 48.0,
		"salt": true, "cold": true, "maxd": 3000.0, "diet": "carn", "biomes": {A: 3, O: 1},
		"depth": [300.0, 2500.0], "aggr": 0.6,
		"desc": "Медленная, но очень живучая акула. Живёт 400 лет в ледяной тьме.",
		"art": {"plan": "shark", "h": 0.18, "np": 0.4, "c1": Color("4a4c4a"), "c2": Color("8a8a84"), "c3": Color("3a3c3a"), "eye": 1.6, "small_fins": true}}
	S["saltcroc"] = {"name": "Гребнистый крокодил", "tier": 5, "parents": ["caiman", "electric_eel"], "size": 300.0, "speed": 220.0, "hp": 620.0, "bite": 85.0,
		"fresh": true, "salt": true, "maxd": 500.0, "air": 150.0, "diet": "carn", "ability": "power_bite", "biomes": {SW: 2, E: 3},
		"depth": [0.0, 300.0], "aggr": 0.9,
		"desc": "Крупнейшая рептилия планеты. Плавает и в реках, и в море.",
		"art": {"plan": "croc", "c1": Color("5a5a34"), "c2": Color("d8d0a0"), "c3": Color("3a3a22")}}
	# ====================================================== ТИР 6
	S["orca"] = {"name": "Касатка", "tier": 6, "parents": ["dolphin", "seal", "great_white"], "size": 480.0, "speed": 460.0, "hp": 950.0, "bite": 115.0,
		"salt": true, "cold": true, "maxd": 1200.0, "air": 420.0, "diet": "carn", "ability": "fear", "biomes": {O: 2, A: 2, K: 1},
		"depth": [0.0, 600.0], "school": 3, "aggr": 0.8,
		"desc": "Кит-убийца — абсолютный хищник. Охотится даже на акул и китов.",
		"art": {"plan": "whale", "h": 0.22, "head": "round", "dorsal": "tall", "c1": Color("141618"), "c2": Color("f4f4f4"), "patch": "orca", "flip": 22.0}}
	S["sperm_whale"] = {"name": "Кашалот", "tier": 6, "parents": ["giant_squid", "dolphin"], "size": 650.0, "speed": 300.0, "hp": 1450.0, "bite": 125.0,
		"salt": true, "cold": true, "maxd": 4200.0, "air": 600.0, "diet": "carn", "ability": "sonar", "biomes": {O: 3, T: 2},
		"depth": [0.0, 3000.0], "aggr": 0.4,
		"desc": "Чемпион по нырянию. Спускается в бездну охотиться на гигантских кальмаров.",
		"art": {"plan": "whale", "h": 0.22, "head": "square", "dorsal": "hump", "c1": Color("4a4642"), "c2": Color("6a6560"), "flip": 12.0, "wrinkles": true}}
	S["blue_whale"] = {"name": "Синий кит", "tier": 6, "parents": ["manta", "dolphin"], "size": 900.0, "speed": 330.0, "hp": 2100.0, "bite": 20.0,
		"salt": true, "cold": true, "maxd": 800.0, "air": 500.0, "diet": "filter", "biomes": {O: 3, A: 1},
		"depth": [0.0, 500.0], "aggr": 0.0,
		"desc": "Самое большое животное в истории Земли! Питается крилем, процеживая тонны воды.",
		"art": {"plan": "whale", "h": 0.15, "head": "round", "dorsal": "small", "c1": Color("4a6a8a"), "c2": Color("8aa4b8"), "grooves": true, "spots": true, "flip": 18.0}}
	S["narwhal"] = {"name": "Нарвал", "tier": 6, "parents": ["seal"], "size": 320.0, "speed": 300.0, "hp": 620.0, "bite": 65.0,
		"salt": true, "cold": true, "maxd": 1800.0, "air": 400.0, "diet": "carn", "ability": "dash", "biomes": {A: 3},
		"depth": [0.0, 1200.0], "school": 3, "aggr": 0.3,
		"desc": "Морской единорог с бивнем длиной в три метра.",
		"art": {"plan": "whale", "h": 0.2, "head": "round", "dorsal": "none", "c1": Color("8a8a86"), "c2": Color("d8d8d0"), "tusk": true, "spots": true, "flip": 12.0}}
	S["bowhead"] = {"name": "Гренландский кит", "tier": 6, "parents": ["seal", "manta"], "size": 750.0, "speed": 250.0, "hp": 1900.0, "bite": 15.0,
		"salt": true, "cold": true, "maxd": 600.0, "air": 600.0, "diet": "filter", "ability": "", "biomes": {A: 3},
		"depth": [0.0, 400.0], "aggr": 0.0, "icebreaker": true,
		"desc": "Арктический великан с гигантской головой. Пробивает лёд, чтобы дышать (дышит даже подо льдом).",
		"art": {"plan": "whale", "h": 0.26, "head": "bow", "dorsal": "none", "c1": Color("1e2024"), "c2": Color("2e3034"), "chin": true, "flip": 14.0}}
	S["megalodon"] = {"name": "Мегалодон", "tier": 6, "parents": ["great_white", "hammerhead"], "size": 750.0, "speed": 420.0, "hp": 1900.0, "bite": 230.0,
		"salt": true, "maxd": 2000.0, "diet": "carn", "ability": "fear", "biomes": {O: 2},
		"depth": [100.0, 1500.0], "aggr": 1.0, "npc": false,
		"desc": "Доисторическая суперакула длиной 18 метров. Её укус — сильнейший в истории.",
		"art": {"plan": "shark", "h": 0.24, "c1": Color("4a5058"), "c2": Color("e0e2e4"), "c3": Color("3a4048"), "eye": 1.8, "scars": true}}
	# ====================================================== ТИР 7
	S["mosasaur"] = {"name": "Мозазавр", "tier": 7, "parents": ["megalodon", "saltcroc", "orca"], "size": 1000.0, "speed": 440.0, "hp": 3300.0, "bite": 330.0,
		"salt": true, "cold": true, "maxd": 1600.0, "air": 600.0, "diet": "carn", "ability": "fear", "biomes": {O: 1},
		"depth": [100.0, 1200.0], "aggr": 1.0, "npc": false,
		"desc": "Морской ящер — властелин древних океанов. Вершина эволюции!",
		"art": {"plan": "croc", "c1": Color("3a4a5a"), "c2": Color("c8d0c8"), "c3": Color("2a3440"), "flippers": true}}
	S["kraken"] = {"name": "Кракен", "tier": 7, "parents": ["giant_squid", "sperm_whale"], "size": 1000.0, "speed": 330.0, "hp": 3100.0, "bite": 260.0,
		"salt": true, "cold": true, "maxd": 12600.0, "diet": "carn", "ability": "krakenfear", "biomes": {T: 1},
		"depth": [3000.0, 12000.0], "aggr": 1.0, "npc": false, "glow": Color(1.0, 0.3, 0.4, 1.0),
		"desc": "Мифический владыка Марианской впадины. Повелевает тьмой бездны.",
		"art": {"plan": "squid", "c1": Color("5a1a3a"), "c2": Color("a04a6a"), "c3": Color("3a0a2a"), "giant": true, "kraken": true}}

	# ====================================================== ТОЛЬКО NPC
	S["larva"] = {"name": "Личинка комара", "size": 6.0, "speed": 30.0, "hp": 2.0, "bite": 0.0, "fresh": true, "salt": false,
		"diet": "herb", "biomes": {F: 4, SW: 5}, "depth": [10.0, 250.0], "aggr": 0.0,
		"art": {"plan": "larva", "c1": Color("7a6a4a")}}
	S["shrimp"] = {"name": "Креветка", "size": 9.0, "speed": 70.0, "hp": 4.0, "bite": 1.0, "fresh": true, "salt": true,
		"diet": "herb", "biomes": {F: 2, SW: 2, E: 2, R: 2, K: 2}, "depth": [40.0, 800.0], "aggr": 0.0,
		"art": {"plan": "shrimp", "c1": Color("e0a080")}}
	S["krill"] = {"name": "Криль", "size": 7.0, "speed": 60.0, "hp": 2.0, "bite": 0.0, "cold": true,
		"diet": "herb", "biomes": {A: 4, O: 2}, "depth": [20.0, 600.0], "school": 14, "aggr": 0.0,
		"art": {"plan": "shrimp", "c1": Color("e8604a")}}
	S["tadpole"] = {"name": "Головастик", "size": 11.0, "speed": 60.0, "hp": 5.0, "bite": 1.0, "fresh": true, "salt": false,
		"diet": "herb", "biomes": {SW: 4, F: 2}, "depth": [10.0, 250.0], "school": 6, "aggr": 0.0,
		"art": {"plan": "tadpole", "c1": Color("3a3424")}}
	S["minnow"] = {"name": "Гольян", "size": 16.0, "speed": 120.0, "hp": 8.0, "bite": 2.0, "fresh": true, "salt": false,
		"diet": "omni", "biomes": {F: 4, SW: 1}, "depth": [20.0, 400.0], "school": 10, "aggr": 0.0,
		"art": {"plan": "fish", "h": 0.2, "c1": Color("7a8a6a"), "c2": Color("e8ecd8"), "c3": Color("a0a890"), "pattern": "line", "pc": Color("3a4a2a"), "eye": 6.0}}
	S["carp"] = {"name": "Карп", "size": 70.0, "speed": 100.0, "hp": 70.0, "bite": 5.0, "fresh": true, "salt": false,
		"diet": "herb", "biomes": {F: 3, SW: 2}, "depth": [60.0, 700.0], "school": 3, "aggr": 0.0,
		"art": {"plan": "fish", "h": 0.32, "c1": Color("8a6a2a"), "c2": Color("e8c870"), "c3": Color("a07a3a"), "pattern": "scales", "pc": Color("6a4a1a"), "barbels": 6.0, "dorsal": "long_low", "eye": 3.5}}
	S["koi"] = {"name": "Золотая рыбка", "size": 30.0, "speed": 90.0, "hp": 18.0, "bite": 2.0, "fresh": true, "salt": false,
		"diet": "herb", "biomes": {F: 2}, "depth": [30.0, 300.0], "school": 3, "aggr": 0.0,
		"art": {"plan": "fish", "h": 0.34, "c1": Color("f07a1a"), "c2": Color("ffd08a"), "c3": Color("ff9a40"), "tail": "veil", "eye": 5.0}}
	S["frog"] = {"name": "Лягушка", "size": 28.0, "speed": 80.0, "hp": 14.0, "bite": 3.0, "fresh": true, "salt": false,
		"diet": "carn", "biomes": {SW: 4, F: 1}, "depth": [0.0, 200.0], "aggr": 0.1,
		"art": {"plan": "frog", "c1": Color("5a8a2a"), "c2": Color("d8e0a0")}}
	S["gar"] = {"name": "Панцирник", "size": 170.0, "speed": 200.0, "hp": 170.0, "bite": 28.0, "fresh": true, "salt": true,
		"diet": "carn", "biomes": {SW: 2, F: 1, E: 1}, "depth": [30.0, 400.0], "aggr": 0.8,
		"art": {"plan": "fish", "h": 0.11, "np": 0.95, "c1": Color("5a5a3a"), "c2": Color("d8d0a0"), "c3": Color("6a5a3a"), "tail": "round", "dorsal": "small", "dx": -22.0, "snout": 14.0, "mouth": "teeth", "pattern": "spots", "pc": Color("2a2a1a"), "eye": 2.5}}
	S["arapaima"] = {"name": "Арапайма", "size": 240.0, "speed": 150.0, "hp": 260.0, "bite": 30.0, "fresh": true, "salt": false,
		"diet": "carn", "biomes": {F: 1, SW: 1}, "depth": [60.0, 700.0], "aggr": 0.5,
		"art": {"plan": "fish", "h": 0.16, "np": 0.6, "c1": Color("4a5a4a"), "c2": Color("c84a3a"), "c3": Color("8a3a2a"), "tail": "round", "dorsal": "small", "dx": -20.0, "eye": 2.0}}
	S["clownfish"] = {"name": "Рыба-клоун", "size": 16.0, "speed": 90.0, "hp": 8.0, "bite": 2.0,
		"diet": "omni", "biomes": {R: 4}, "depth": [30.0, 300.0], "school": 3, "aggr": 0.0,
		"art": {"plan": "fish", "h": 0.38, "np": 0.4, "c1": Color("f06a10"), "c2": Color("ff8a2a"), "c3": Color("f07a20"), "pattern": "clown", "tail": "round", "eye": 6.0}}
	S["tang"] = {"name": "Голубой хирург", "size": 26.0, "speed": 120.0, "hp": 14.0, "bite": 2.0,
		"diet": "herb", "biomes": {R: 4}, "depth": [30.0, 350.0], "school": 6, "aggr": 0.0,
		"art": {"plan": "fish", "h": 0.45, "np": 0.45, "c1": Color("1a4ad0"), "c2": Color("3a7af0"), "c3": Color("f0d010"), "pattern": "tang", "pc": Color("0a1440"), "dorsal": "long_low", "eye": 5.0, "tail": "truncate"}}
	S["angelfish"] = {"name": "Рыба-ангел", "size": 32.0, "speed": 100.0, "hp": 18.0, "bite": 3.0,
		"diet": "omni", "biomes": {R: 3}, "depth": [30.0, 400.0], "aggr": 0.0,
		"art": {"plan": "fish", "h": 0.6, "np": 0.4, "c1": Color("f0d020"), "c2": Color("3a6ad0"), "c3": Color("f08020"), "pattern": "stripes", "pc": Color("3060c0"), "dorsal": "angel", "eye": 4.0, "tail": "truncate"}}
	S["parrotfish"] = {"name": "Рыба-попугай", "size": 60.0, "speed": 110.0, "hp": 50.0, "bite": 6.0,
		"diet": "herb", "biomes": {R: 3}, "depth": [30.0, 400.0], "aggr": 0.0,
		"art": {"plan": "fish", "h": 0.32, "np": 0.35, "c1": Color("20a090"), "c2": Color("80e0c0"), "c3": Color("e060a0"), "pattern": "scales", "pc": Color("108070"), "eye": 3.5, "tail": "lunate", "dorsal": "long_low"}}
	S["sardine"] = {"name": "Сардина", "size": 18.0, "speed": 150.0, "hp": 6.0, "bite": 1.0,
		"diet": "herb", "biomes": {R: 1, K: 2, O: 3, E: 1}, "depth": [20.0, 400.0], "school": 16, "aggr": 0.0,
		"art": {"plan": "fish", "h": 0.18, "np": 0.7, "c1": Color("3a6a8a"), "c2": Color("eef4f8"), "c3": Color("8aa0b0"), "pattern": "dots_line", "pc": Color("1a3040"), "eye": 5.5}}
	S["grouper"] = {"name": "Групер", "size": 160.0, "speed": 120.0, "hp": 200.0, "bite": 26.0,
		"diet": "carn", "biomes": {R: 2, K: 1}, "depth": [80.0, 500.0], "aggr": 0.6,
		"art": {"plan": "fish", "h": 0.34, "np": 0.4, "c1": Color("6a5a3a"), "c2": Color("c8b890"), "c3": Color("5a4a2a"), "pattern": "mottle", "pc": Color("3a2e1a"), "mouth": "big", "tail": "round", "dorsal": "spiny", "eye": 2.5}}
	S["reef_shark"] = {"name": "Рифовая акула", "size": 190.0, "speed": 300.0, "hp": 230.0, "bite": 36.0,
		"diet": "carn", "biomes": {R: 2, K: 1}, "depth": [40.0, 500.0], "aggr": 0.8,
		"art": {"plan": "shark", "h": 0.17, "c1": Color("8a8a7a"), "c2": Color("eeeee6"), "c3": Color("3a3a34"), "tips": Color("1a1a1a"), "eye": 2.5}}
	S["jelly"] = {"name": "Медуза", "size": 40.0, "speed": 30.0, "hp": 10.0, "bite": 0.0, "jelly": true, "upright": true, "sting": 6.0,
		"diet": "herb", "biomes": {R: 1, K: 1, O: 3, A: 1}, "depth": [20.0, 900.0], "aggr": 0.0, "glow": Color(0.6, 0.7, 1.0, 0.6),
		"art": {"plan": "jelly", "c1": Color(0.75, 0.6, 0.95, 0.55), "c2": Color(0.9, 0.7, 1.0, 0.5)}}
	S["moon_jelly"] = {"name": "Ушастая медуза", "size": 30.0, "speed": 25.0, "hp": 8.0, "bite": 0.0, "jelly": true, "upright": true, "sting": 2.0,
		"diet": "herb", "biomes": {E: 2, K: 1, O: 1, A: 2}, "depth": [20.0, 500.0], "school": 4, "aggr": 0.0,
		"art": {"plan": "jelly", "c1": Color(0.85, 0.9, 1.0, 0.45), "c2": Color(0.95, 0.85, 1.0, 0.4), "moon": true}}
	S["crab"] = {"name": "Краб", "size": 26.0, "speed": 50.0, "hp": 20.0, "bite": 4.0, "fresh": true, "salt": true, "bottom": true, "upright": true,
		"diet": "omni", "biomes": {R: 2, K: 2, E: 2, A: 1, F: 1}, "depth": [0.0, 2000.0], "aggr": 0.1,
		"art": {"plan": "crab", "c1": Color("c0482a")}}
	S["lanternfish"] = {"name": "Светящийся анчоус", "size": 14.0, "speed": 110.0, "hp": 5.0, "bite": 1.0,
		"diet": "herb", "biomes": {O: 3, T: 3}, "depth": [700.0, 3500.0], "school": 10, "aggr": 0.0, "glow": Color(0.3, 0.8, 1.0, 0.7),
		"art": {"plan": "fish", "h": 0.22, "c1": Color("2a3a4a"), "c2": Color("8a9aa8"), "c3": Color("3a4a5a"), "pattern": "photophores", "pc": Color(0.5, 0.95, 1.0), "eye": 7.0}}
	S["hatchetfish"] = {"name": "Рыба-топорик", "size": 12.0, "speed": 80.0, "hp": 4.0, "bite": 1.0,
		"diet": "herb", "biomes": {O: 2, T: 3}, "depth": [900.0, 4500.0], "school": 6, "aggr": 0.0, "glow": Color(0.4, 0.7, 1.0, 0.6),
		"art": {"plan": "fish", "h": 0.55, "np": 0.35, "c1": Color("8090a0"), "c2": Color("d0dce8"), "c3": Color("6a7a8a"), "pattern": "photophores", "pc": Color(0.5, 0.9, 1.0), "eye": 9.0}}
	S["gulper"] = {"name": "Мешкорот", "size": 120.0, "speed": 90.0, "hp": 60.0, "bite": 20.0,
		"diet": "carn", "biomes": {T: 3, O: 1}, "depth": [1500.0, 8000.0], "aggr": 0.5, "glow": Color(1.0, 0.4, 0.6, 0.7),
		"art": {"plan": "eel", "h": 0.06, "c1": Color("1e1a1e"), "c2": Color("2e2830"), "c3": Color("1e1a1e"), "mouth": "gulper", "eye": 1.5}}
	S["vampire_squid"] = {"name": "Адский вампир", "size": 40.0, "speed": 90.0, "hp": 22.0, "bite": 5.0,
		"diet": "omni", "biomes": {T: 3, O: 1}, "depth": [1500.0, 5000.0], "aggr": 0.1, "glow": Color(0.4, 0.6, 1.0, 0.7),
		"art": {"plan": "octopus", "c1": Color("6a1a2a"), "c2": Color("3a0a1a"), "c3": Color("1a0a0e"), "webbed": true}}
	S["dumbo"] = {"name": "Осьминог Дамбо", "size": 45.0, "speed": 70.0, "hp": 26.0, "bite": 4.0,
		"diet": "carn", "biomes": {T: 4}, "depth": [3000.0, 9000.0], "aggr": 0.0,
		"art": {"plan": "octopus", "c1": Color("e8a0b0"), "c2": Color("f8d0d8"), "c3": Color("f0c0c8"), "dumbo": true}}
	S["snailfish"] = {"name": "Морской слизень", "size": 28.0, "speed": 60.0, "hp": 12.0, "bite": 3.0,
		"diet": "carn", "biomes": {T: 4}, "depth": [6800.0, 11800.0], "school": 3, "aggr": 0.0,
		"art": {"plan": "fish", "h": 0.24, "np": 0.3, "c1": Color(0.95, 0.85, 0.85, 0.7), "c2": Color(1.0, 0.9, 0.9, 0.7), "c3": Color(0.95, 0.85, 0.9, 0.5), "tail": "none", "dorsal": "long_low", "eye": 3.0}}
	S["amphipod"] = {"name": "Гигантский бокоплав", "size": 18.0, "speed": 50.0, "hp": 6.0, "bite": 1.0,
		"diet": "omni", "biomes": {T: 4}, "depth": [8000.0, 12100.0], "school": 5, "aggr": 0.0,
		"art": {"plan": "shrimp", "c1": Color("f0e8e0"), "amphipod": true}}
	S["oarfish"] = {"name": "Сельдяной король", "size": 520.0, "speed": 80.0, "hp": 200.0, "bite": 4.0,
		"diet": "herb", "biomes": {O: 2}, "depth": [300.0, 1200.0], "aggr": 0.0,
		"art": {"plan": "eel", "h": 0.035, "c1": Color("c8ccd8"), "c2": Color("eef0f4"), "c3": Color("e0302a"), "crest": true, "eye": 1.2}}
	S["sunfish"] = {"name": "Рыба-луна", "size": 220.0, "speed": 70.0, "hp": 260.0, "bite": 3.0,
		"diet": "herb", "biomes": {O: 2}, "depth": [20.0, 600.0], "aggr": 0.0,
		"art": {"plan": "fish", "h": 0.85, "np": 0.35, "end": -38.0, "c1": Color("8a9098"), "c2": Color("d8dce0"), "c3": Color("7a8088"), "tail": "clavus", "dorsal": "mola", "eye": 2.5, "pect": false}}
	S["icefish"] = {"name": "Ледяная рыба", "size": 40.0, "speed": 100.0, "hp": 20.0, "bite": 3.0, "cold": true,
		"diet": "carn", "biomes": {A: 4}, "depth": [60.0, 1500.0], "school": 4, "aggr": 0.0,
		"art": {"plan": "fish", "h": 0.16, "np": 0.85, "c1": Color(0.85, 0.92, 0.95, 0.6), "c2": Color(0.95, 0.98, 1.0, 0.6), "c3": Color(0.9, 0.95, 1.0, 0.45), "eye": 4.5, "dorsal": "double"}}
	S["arctic_char"] = {"name": "Голец", "size": 60.0, "speed": 160.0, "hp": 45.0, "bite": 7.0, "cold": true, "fresh": true,
		"diet": "carn", "biomes": {A: 3}, "depth": [30.0, 600.0], "school": 4, "aggr": 0.2,
		"art": {"plan": "fish", "h": 0.22, "c1": Color("4a5a6a"), "c2": Color("e06a3a"), "c3": Color("e07a4a"), "pattern": "spots", "pc": Color("f0d0b0"), "eye": 3.5}}
	S["beluga"] = {"name": "Белуха", "size": 380.0, "speed": 260.0, "hp": 520.0, "bite": 30.0, "cold": true, "air": 400.0,
		"diet": "carn", "biomes": {A: 2}, "depth": [0.0, 500.0], "school": 3, "aggr": 0.1,
		"art": {"plan": "whale", "h": 0.24, "head": "melon", "dorsal": "none", "c1": Color("eef0f2"), "c2": Color("f8f8f8"), "flip": 14.0}}
	S["humpback"] = {"name": "Горбатый кит", "size": 720.0, "speed": 220.0, "hp": 1600.0, "bite": 10.0, "cold": true, "air": 600.0,
		"diet": "filter", "biomes": {O: 2, A: 1}, "depth": [0.0, 500.0], "aggr": 0.0,
		"art": {"plan": "whale", "h": 0.22, "head": "round", "dorsal": "hump", "c1": Color("2a2e36"), "c2": Color("dcdcdc"), "grooves": true, "flip": 34.0, "knobs": true}}
	S["polar_bear"] = {"name": "Белый медведь", "size": 260.0, "speed": 170.0, "hp": 480.0, "bite": 70.0, "cold": true, "air": 120.0,
		"diet": "carn", "biomes": {A: 1}, "depth": [0.0, 120.0], "aggr": 0.9,
		"art": {"plan": "bear", "c1": Color("f4f0e4"), "c2": Color("e0dccc")}}
	S["seahorse"] = {"name": "Морской конёк", "size": 22.0, "speed": 35.0, "hp": 8.0, "bite": 1.0, "upright": true,
		"diet": "herb", "biomes": {R: 2, K: 2}, "depth": [40.0, 400.0], "aggr": 0.0,
		"art": {"plan": "seahorse", "c1": Color("e8a030")}}
