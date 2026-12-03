class_name Stages
extends RefCounted
## Regional stages + colour themes (ported from the Congkak Nusantara prototype).

const KEYS := ["bg_top", "bg_mid", "bg_bot", "board1", "board2", "board3", "border",
	"pit1", "pit2", "pit3", "accent", "accent2", "seed_main", "seed_light", "seed_dark"]

const DEFAULT_HEX := ["1a0f08", "28150b", "140b06", "7c3f1d", "4e240e", "2f1406", "d97706",
	"210e05", "3d1c0b", "592b12", "f59e0b", "fde047", "dc2626", "fca5a5", "450a0a"]

const LIST := [
	{
		"id": 1, "state": "Pulau Pinang", "challenger": "Cikgu Amirul", "initial": "A", "food": "Nasi Kandar & Char Kuey Teow",
		"hex": ["082026", "0f343d", "06171c", "155e75", "0e4152", "082733", "2dd4bf", "051921", "0b2d3b", "134e63", "2dd4bf", "99f6e4", "ea580c", "fed7aa", "7c2d12"],
		"audio": [380.0, 18.0],
		"BM": {"region": "Wilayah Utara", "title": "Guru Sejarah George Town", "landmark": "Jambatan Pulau Pinang & Rumah Kedai George Town",
			"quote": "Dari Bukit Bendera ke George Town, mari kita lihat siapa lebih pantas mengira biji!"},
		"EN": {"region": "Northern Region", "title": "George Town Heritage Educator", "landmark": "Penang Bridge & George Town Shophouses",
			"quote": "From Penang Hill to George Town, let's see who counts seeds faster!"},
	},
	{
		"id": 2, "state": "Kelantan", "challenger": "Mek Siti", "initial": "S", "food": "Nasi Kerabu Biru & Kuih Akok",
		"hex": ["161233", "241d4d", "0e0b24", "3730a3", "251f6e", "171347", "fbbf24", "0d0a29", "1c174f", "2e2778", "fbbf24", "fef08a", "eab308", "fef9c3", "713f12"],
		"audio": [310.0, 14.0],
		"BM": {"region": "Pantai Timur", "title": "Penghulu Seni Wau & Songket", "landmark": "Istana Balai Besar & Wau Bulan",
			"quote": "Halus tenunan songket Kelantan, halus lagi langkah congkak di Pantai Timur."},
		"EN": {"region": "East Coast", "title": "Master of Wau & Songket Craft", "landmark": "Istana Balai Besar & Wau Bulan",
			"quote": "As intricate as Kelantanese songket weaving are our congkak moves on the East Coast."},
	},
	{
		"id": 3, "state": "Kuala Lumpur", "challenger": "Irfan Hakim", "initial": "I", "food": "Nasi Lemak Sambal & Satay",
		"hex": ["18181b", "27272a", "09090b", "52525b", "3f3f46", "27272a", "f43f5e", "121214", "222226", "36363d", "fb7185", "fecdd3", "e11d48", "fecdd3", "4c0519"],
		"audio": [420.0, 20.0],
		"BM": {"region": "Wilayah Tengah", "title": "Ahli Strategi Kota Raya", "landmark": "Menara Berkembar Petronas & Bangunan Sultan Abdul Samad",
			"quote": "Di kota metropolitan Kuala Lumpur, strategi pantas dan tepat menentukan juara!"},
		"EN": {"region": "Central Region", "title": "Metropolis Tactician", "landmark": "Petronas Twin Towers & Sultan Abdul Samad Building",
			"quote": "In bustling Kuala Lumpur, sharp calculation and speed crown the champion!"},
	},
	{
		"id": 4, "state": "Melaka", "challenger": "Puan Aisyah", "initial": "P", "food": "Asam Pedas & Cendol Gula Melaka",
		"hex": ["2b0909", "450f0f", "1c0505", "991b1b", "6b1212", "450a0a", "f59e0b", "240505", "420a0a", "661111", "f59e0b", "fde68a", "f97316", "ffedd5", "7c2d12"],
		"audio": [295.0, 15.0],
		"BM": {"region": "Wilayah Selatan", "title": "Bonda Warisan Kesultanan", "landmark": "Kota A Famosa & Bangunan Stadthuys",
			"quote": "Di mana lagi lahirnya tradisi congkak istana jika bukan di bumi bersejarah Melaka!"},
		"EN": {"region": "Southern Region", "title": "Matriarch of Royal Heritage", "landmark": "A Famosa Fortress & The Stadthuys",
			"quote": "Where else did royal palace congkak flourish if not in historic Melaka!"},
	},
	{
		"id": 5, "state": "Sarawak", "challenger": "Jaguh Balang", "initial": "J", "food": "Laksa Sarawak & Kek Lapis",
		"hex": ["1c1208", "2e1d0d", "120b04", "78350f", "451a03", "270e02", "ef4444", "170802", "301204", "4d1e08", "f87171", "fde047", "10b981", "a7f3d0", "064e3b"],
		"audio": [260.0, 16.0],
		"BM": {"region": "Malaysia Timur (Borneo)", "title": "Mahaguru Bumi Kenyalang", "landmark": "DUN Sarawak & Bumi Kenyalang",
			"quote": "Agi Idup Agi Ngelaban! Tunjukkan kehebatanmu di pentas terakhir Bumi Kenyalang!"},
		"EN": {"region": "East Malaysia (Borneo)", "title": "Grandmaster of Land of the Hornbills", "landmark": "Sarawak State Legislative Assembly (DUN)",
			"quote": "Agi Idup Agi Ngelaban! Prove your mastery in the final arena of Borneo!"},
	},
]

static func theme_from(hex: Array) -> Dictionary:
	var d := {}
	for i in KEYS.size():
		d[KEYS[i]] = Color.html("#" + hex[i])
	return d

static func default_theme() -> Dictionary:
	return theme_from(DEFAULT_HEX)

static func theme_of(stage_index: int) -> Dictionary:
	return theme_from(LIST[stage_index]["hex"])

static func lerp_theme(a: Dictionary, b: Dictionary, t: float) -> Dictionary:
	var d := {}
	for k in KEYS:
		d[k] = (a[k] as Color).lerp(b[k], t)
	return d

## Faint landmark line-art in a 200x200 box: array of polylines.
static func landmark(stage_index: int) -> Array:
	match stage_index:
		0: # bridge + tower
			return [[Vector2(10, 150), Vector2(60, 138), Vector2(100, 134), Vector2(140, 138), Vector2(190, 150)],
				[Vector2(62, 142), Vector2(68, 55), Vector2(74, 142)], [Vector2(126, 142), Vector2(132, 55), Vector2(138, 142)],
				[Vector2(68, 62), Vector2(25, 146)], [Vector2(68, 62), Vector2(100, 140)],
				[Vector2(132, 62), Vector2(100, 140)], [Vector2(132, 62), Vector2(175, 146)]]
		1: # wau bulan
			return [[Vector2(100, 25), Vector2(135, 48), Vector2(175, 75), Vector2(140, 84), Vector2(100, 95), Vector2(60, 84), Vector2(25, 75), Vector2(65, 48), Vector2(100, 25)],
				[Vector2(100, 95), Vector2(145, 120), Vector2(145, 165), Vector2(112, 148), Vector2(100, 155), Vector2(88, 148), Vector2(55, 165), Vector2(55, 120), Vector2(100, 95)],
				[Vector2(100, 20), Vector2(100, 170)]]
		2: # twin towers
			return [[Vector2(64, 170), Vector2(64, 55), Vector2(75, 22), Vector2(86, 55), Vector2(86, 170)],
				[Vector2(114, 170), Vector2(114, 55), Vector2(125, 22), Vector2(136, 55), Vector2(136, 170)],
				[Vector2(86, 102), Vector2(114, 102)], [Vector2(86, 108), Vector2(114, 108)]]
		3: # A Famosa gate
			return [[Vector2(50, 165), Vector2(50, 85), Vector2(75, 65), Vector2(100, 42), Vector2(125, 65), Vector2(150, 85), Vector2(150, 165), Vector2(50, 165)],
				[Vector2(82, 165), Vector2(82, 125), Vector2(90, 108), Vector2(100, 103), Vector2(110, 108), Vector2(118, 125), Vector2(118, 165)]]
		_: # DUN umbrella roof
			return [[Vector2(30, 90), Vector2(100, 30), Vector2(170, 90), Vector2(30, 90)],
				[Vector2(100, 30), Vector2(100, 15)], [Vector2(45, 90), Vector2(45, 165)],
				[Vector2(155, 90), Vector2(155, 165)], [Vector2(45, 165), Vector2(155, 165)],
				[Vector2(75, 90), Vector2(75, 165)], [Vector2(125, 90), Vector2(125, 165)]]
