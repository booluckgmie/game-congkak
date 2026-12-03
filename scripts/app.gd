extends Node
## Global state: profile, progress, language, fonts, procedural sound.

signal lang_changed

const SAVE_PATH := "user://congkak_save.cfg"
const AVATAR_COUNT := 4

var lang := "BM"
var player_name := ""
var avatar := 0
var difficulty := "medium"
var unlocked := 1
var completed: Array = []
var sound_on := true
var rules := "traditional"   # traditional | quick

var f_body: Font
var f_bold: Font
var f_xbold: Font
var f_display: Font
var theme := Theme.new()

# Current match request (set by menus, read by the game screen).
var match_mode := "direct"   # direct | story | pvp
var match_stage := 0

var _tones := {}
var _players: Array[AudioStreamPlayer] = []

func _ready() -> void:
	_load_fonts()
	_load()
	for i in 6:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)

func _weighted(base: FontFile, weight: float) -> FontVariation:
	var fv := FontVariation.new()
	fv.base_font = base
	var ts := TextServerManager.get_primary_interface()
	if ts != null:
		fv.variation_opentype = {ts.name_to_tag("weight"): weight}
	return fv

func _load_fonts() -> void:
	var body: FontFile = load("res://assets/fonts/PlusJakartaSans.ttf")
	var disp: FontFile = load("res://assets/fonts/Cinzel.ttf")
	f_body = _weighted(body, 500.0)
	f_bold = _weighted(body, 700.0)
	f_xbold = _weighted(body, 800.0)
	f_display = _weighted(disp, 800.0)
	theme.default_font = f_body
	theme.default_font_size = 16

# ---------------------------------------------------------------- persistence
func _load() -> void:
	var cf := ConfigFile.new()
	if cf.load(SAVE_PATH) != OK:
		return
	lang = cf.get_value("p", "lang", lang)
	player_name = cf.get_value("p", "name", "")
	avatar = cf.get_value("p", "avatar", 0)
	difficulty = cf.get_value("p", "difficulty", difficulty)
	unlocked = cf.get_value("p", "unlocked", 1)
	completed = cf.get_value("p", "completed", [])
	sound_on = cf.get_value("p", "sound", true)
	rules = cf.get_value("p", "rules", "traditional")

func save() -> void:
	var cf := ConfigFile.new()
	cf.set_value("p", "lang", lang)
	cf.set_value("p", "name", player_name)
	cf.set_value("p", "avatar", avatar)
	cf.set_value("p", "difficulty", difficulty)
	cf.set_value("p", "unlocked", unlocked)
	cf.set_value("p", "completed", completed)
	cf.set_value("p", "sound", sound_on)
	cf.set_value("p", "rules", rules)
	cf.save(SAVE_PATH)

func set_lang(l: String) -> void:
	if l == lang:
		return
	lang = l
	save()
	lang_changed.emit()

func complete_stage(stage_index: int) -> void:
	var id: int = Stages.LIST[stage_index]["id"]
	if not completed.has(id):
		completed.append(id)
	unlocked = maxi(unlocked, mini(id + 1, Stages.LIST.size()))
	save()

func rank_title() -> String:
	return t("rank_%d" % mini(completed.size(), 5))

# ---------------------------------------------------------------- strings
func t(key: String, args: Array = []) -> String:
	if not STR.has(key):
		return key
	var s: String = STR[key][0 if lang == "BM" else 1]
	return (s % args) if not args.is_empty() else s

const STR := {
	"tagline": ["Warisan Permainan Tradisional", "Traditional Heritage Game"],
	"footer": ["7-Lubang Tradisional • Edisi Melayu Nusantara", "Traditional 7-Pit • Malay Nusantara Edition"],
	"loading_1": ["Menyusun papan congkak...", "Arranging the congkak board..."],
	"loading_2": ["Mengumpul biji saga...", "Gathering saga seeds..."],
	"loading_3": ["Sedia bermain!", "Ready to play!"],
	"reg_title": ["Daftar Pemain", "Player Registration"],
	"reg_sub": ["Masukkan nama & pilih lambang warisan anda", "Enter your name & choose a heritage emblem"],
	"reg_name": ["NAMA PEMAIN", "PLAYER NAME"],
	"reg_placeholder": ["cth. Adam, Siti, Harith...", "e.g. Adam, Siti, Harith..."],
	"reg_avatar": ["LAMBANG WARISAN", "HERITAGE EMBLEM"],
	"reg_cta": ["Mula Bermain", "Start Playing"],
	"av_0": ["Bunga Raya", "Hibiscus"], "av_1": ["Wau Bulan", "Wau Bulan"],
	"av_2": ["Keris", "Keris"], "av_3": ["Tengkolok", "Tengkolok"],
	"default_player": ["Pemain", "Player"],
	"hub_welcome": ["Selamat Datang, %s", "Welcome, %s"],
	"hub_edit": ["Ubah", "Edit"],
	"hub_progress": ["KEMAJUAN", "PROGRESS"],
	"hub_diff": ["TAHAP KESUKARAN AI", "AI DIFFICULTY"],
	"diff_easy": ["Santai", "Casual"], "diff_medium": ["Taktikal", "Tactical"], "diff_hard": ["Mahaguru", "Grandmaster"],
	"diff_easy_d": ["Mesra Pemula", "Beginner friendly"], "diff_medium_d": ["Seimbang", "Balanced strategy"], "diff_hard_d": ["Strategi Mendalam", "Deep calculation"],
	"mode_direct": ["Main Terus", "Quick Match"],
	"mode_direct_s": ["Perlawanan pantas menentang jaguh negeri rawak", "Fast match against a random state champion"],
	"mode_story": ["Jelajah Malaysia", "Journey Malaysia"],
	"mode_story_s": ["Mod Cerita: takluk 5 wilayah & budaya negeri", "Story mode: conquer 5 regions & state culture"],
	"mode_pvp": ["Main Berdua", "Two Players"],
	"mode_pvp_s": ["Kongsi skrin bersama rakan atau keluarga", "Share one screen with friends or family"],
	"hub_rules": ["PERATURAN", "RULES"],
	"rules_traditional": ["Tradisional", "Traditional"], "rules_quick": ["Pantas", "Quick"],
	"rules_traditional_d": ["Pembukaan serentak • kampung hangus", "Simultaneous opening • burnt houses"],
	"rules_quick_d": ["Satu pusingan • giliran bergilir", "Single round • alternating turns"],
	"round_n": ["PUSINGAN %d", "ROUND %d"],
	"op_pick": ["Pembukaan serentak: pilih kampung anda", "Simultaneous opening: pick your house"],
	"op_pick_p2": ["Pemain 2: pilih kampung anda", "Player 2: pick your house"],
	"op_run": ["Kedua-dua pemain menyemai serentak...", "Both players sow at once..."],
	"op_choose": ["Rumah! Pilih kampung seterusnya", "Rumah! Pick your next house"],
	"op_choose_p2": ["Rumah Pemain 2! Pilih kampung", "Player 2's rumah! Pick a house"],
	"op_first": ["%s berhenti dahulu - %s bermula", "%s stopped first - %s starts"],
	"rd_title": ["Pusingan %d Tamat", "Round %d Over"],
	"rd_fill": ["%s: %d kampung penuh, %d hangus", "%s: %d full houses, %d burnt"],
	"rd_note": ["Kampung hangus dilangkau semasa menyemai.", "Burnt houses are skipped when sowing."],
	"rd_next": ["Pusingan Seterusnya", "Next Round"],
	"go_cant_fill": ["%s tidak dapat mengisi satu kampung pun.", "%s cannot fill a single house."],
	"rule_5": ["5. Pembukaan: kedua-dua pemain menyemai serentak; yang berhenti dahulu bermula giliran biasa (mod Tradisional).",
		"5. Opening: both players sow simultaneously; whoever stops first plays the first normal turn (Traditional mode)."],
	"rule_6": ["6. Kampung Hangus: selepas pusingan, Rumah diisi semula 7 biji setiap kampung; kampung tak penuh hangus. Tak dapat isi satu kampung = kalah; maksimum 7 pusingan.",
		"6. Burnt houses: after a round each rumah refills houses with 7 seeds; unfilled houses are burnt. Can't fill one house = you lose; max 7 rounds."],
	"tip": ["Setiap negeri ada papan, warna & bunyi yang unik!", "Every state has its own board, colours & sounds!"],
	"back": ["< Lobi", "< Lobby"],
	"story_head": ["Jelajah 5 Wilayah", "Explore 5 Regions"],
	"story_sub": ["Tewaskan jaguh setiap wilayah untuk mara", "Defeat each regional champion to advance"],
	"story_locked": ["Terkunci", "Locked"], "story_ready": ["Cabar", "Challenge"], "story_done": ["Ditakluk", "Conquered"],
	"story_ai": ["Tahap AI: %s", "AI level: %s"],
	"vs_title_story": ["Wilayah %d", "Region %d"], "vs_title_random": ["Perlawanan Rawak", "Random Match"],
	"vs_start": ["Mulakan Perlawanan", "Start Match"],
	"vs_food": ["Makanan ikonik", "Iconic food"],
	"you": ["Anda", "You"], "p2": ["Pemain 2", "Player 2"],
	"rumah_you": ["RUMAH ANDA", "YOUR RUMAH"], "rumah_opp": ["RUMAH LAWAN", "OPP. RUMAH"],
	"rumah_p1": ["RUMAH %s", "%s'S RUMAH"], "rumah_p2": ["RUMAH P2", "P2 RUMAH"],
	"st_your": ["Giliran %s - sentuh lubang yang menyala", "%s's turn - tap a glowing pit"],
	"st_p2": ["Giliran Pemain 2 - sentuh lubang menyala", "Player 2's turn - tap a glowing pit"],
	"st_sow": ["Menyemai biji...", "Sowing seeds..."],
	"st_think": ["%s sedang berfikir...", "%s is thinking..."],
	"st_bonus": ["Bonus Rumah! Giliran tambahan", "Home bonus! Extra turn"],
	"st_relay": ["Jalan terus! Kaut %d biji", "Keep going! Scoop %d seeds"],
	"st_capture": ["Tembak! Rampas %d biji", "Capture! Seized %d seeds"],
	"skip": ["Sentuh untuk laju", "Tap to speed up"],
	"hand": ["TANGAN", "HAND"],
	"menu": ["Menu", "Menu"], "resume": ["Sambung", "Resume"], "rules": ["Peraturan", "Rules"],
	"quit": ["Keluar ke Lobi", "Exit to Lobby"], "close": ["Tutup", "Close"],
	"rule_1": ["1. Menyemai: pilih lubang di baris anda, kaut semua biji dan jatuhkan satu demi satu (langkau Rumah lawan).",
		"1. Sowing: pick a pit on your side, scoop all seeds and drop them one by one (skipping the opponent's Rumah)."],
	"rule_2": ["2. Jalan Terus: jika biji terakhir jatuh ke lubang berisi, kaut semuanya dan teruskan menyemai.",
		"2. Keep going: if your last seed lands in a filled pit, scoop it all up and keep sowing."],
	"rule_3": ["3. Bonus Rumah: biji terakhir tepat di Rumah anda memberi giliran tambahan.",
		"3. Home bonus: ending exactly in your Rumah gives you an extra turn."],
	"rule_4": ["4. Tembak: biji terakhir di lubang kosong anda dan lubang bertentangan berisi? Rampas kedua-duanya!",
		"4. Capture: last seed in your empty pit with seeds opposite? Take both stacks!"],
	"go_win": ["Kemenangan!", "Victory!"], "go_lose": ["Kekalahan", "Defeat"], "go_draw": ["Seri!", "Draw!"],
	"go_win_state": ["%s ditakluk!", "%s conquered!"],
	"go_wins": ["%s Menang!", "%s Wins!"],
	"go_unlocked": ["Wilayah seterusnya dibuka!", "The next region is unlocked!"],
	"go_all": ["Anda menakluk kesemua 5 wilayah!", "You conquered all 5 regions!"],
	"go_lose_sub": ["%s mempertahankan %s.", "%s defended %s."],
	"go_next": ["Wilayah Seterusnya", "Next Region"], "go_map": ["Peta Jelajah", "Journey Map"],
	"go_retry": ["Cuba Lagi", "Retry"], "go_again": ["Main Lagi", "Play Again"], "go_next_random": ["Negeri Rawak Seterusnya", "Next Random State"],
	"go_lobby": ["Ke Lobi", "To Lobby"],
	"culture": ["Budaya", "Culture"],
	"rank_0": ["Pewaris Baru", "New Heir"], "rank_1": ["Pelatih Gelanggang", "Court Apprentice"],
	"rank_2": ["Jaguh Kampung", "Village Champion"], "rank_3": ["Pahlawan Negeri", "State Hero"],
	"rank_4": ["Panglima Nusantara", "Nusantara Commander"], "rank_5": ["Mahaguru Congkak", "Congkak Grandmaster"],
	"regions": ["Wilayah", "Regions"],
}

# ---------------------------------------------------------------- sound
func _tone(freq: float, dur: float, wave: String) -> AudioStreamWAV:
	var key := "%s_%d_%d" % [wave, int(freq), int(dur * 1000)]
	if _tones.has(key):
		return _tones[key]
	var rate := 22050
	var n := int(rate * dur)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var ph := float(i) / rate * freq
		var s: float
		match wave:
			"triangle": s = absf(fposmod(ph, 1.0) * 4.0 - 2.0) - 1.0
			"noise": s = randf() * 2.0 - 1.0
			_: s = sin(ph * TAU)
		var env := exp(-float(i) / n * 5.0) * minf(1.0, float(i) / 90.0)
		data.encode_s16(i * 2, int(clampf(s * env * 0.45, -1.0, 1.0) * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.data = data
	_tones[key] = w
	return w

func _play(stream: AudioStream, pitch := 1.0) -> void:
	if not sound_on:
		return
	for p in _players:
		if not p.playing:
			p.stream = stream
			p.pitch_scale = pitch
			p.play()
			return

## kind: drop | scoop | capture | bonus | win | lose | tap. audio = [base_freq, step].
func sfx(kind: String, combo := 0, audio: Array = [340.0, 16.0]) -> void:
	var base: float = audio[0]
	var step: float = audio[1]
	match kind:
		"drop": _play(_tone(base + step * mini(combo, 14), 0.12, "triangle"))
		"scoop": _play(_tone(base * 0.55, 0.16, "noise"), 0.9)
		"capture":
			_play(_tone(base * 1.5, 0.25, "sine"))
			_play(_tone(base * 2.0, 0.3, "triangle"))
		"bonus":
			_play(_tone(base * 1.25, 0.2, "sine"))
			_play(_tone(base * 1.9, 0.32, "sine"))
		"win": _play(_tone(base * 2.0, 0.5, "sine"))
		"lose": _play(_tone(base * 0.5, 0.5, "triangle"))
		_: _play(_tone(base * 1.2, 0.07, "sine"))
