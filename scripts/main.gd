extends Control
## Root: shared themed background + screen navigation.

var bg: ThemedBG
var screens := {}
var current: Screen
var _from := {}
var _to := {}
var _tt := 1.0
var _dur := 1.0
var _switching := false

func _ready() -> void:
	get_window().theme = App.theme
	UI.fill(self)
	bg = ThemedBG.new()
	add_child(bg)
	UI.fill(bg)
	screens = {"splash": SplashScreen.new(), "hub": HubScreen.new(), "story": StoryScreen.new(), "game": GameScreen.new()}
	for k in screens:
		var s: Screen = screens[k]
		s.main = self
		add_child(s)
		UI.fill(s)
	App.lang_changed.connect(func(): UI.refresh_tr(self))
	go("splash")

func _process(delta: float) -> void:
	if _tt < 1.0:
		_tt = minf(1.0, _tt + delta / _dur)
		bg.set_th(Stages.lerp_theme(_from, _to, _tt * _tt * (3.0 - 2.0 * _tt)))

func fade_theme(to: Dictionary, dur := 1.2) -> void:
	_from = bg.th
	_to = to
	_dur = maxf(dur, 0.01)
	_tt = 0.0

func set_theme_now(to: Dictionary) -> void:
	_tt = 1.0
	bg.set_th(to)

func go(name: String) -> void:
	if _switching:
		return
	_switching = true
	if name != "game":
		Music.play("menu")
	var next: Screen = screens[name]
	if current != null:
		var out := create_tween()
		out.tween_property(current, "modulate:a", 0.0, 0.18)
		await out.finished
		current.visible = false
		current.exit()
	current = next
	next.modulate.a = 0.0
	next.visible = true
	next.enter()
	var tw := create_tween()
	tw.tween_property(next, "modulate:a", 1.0, 0.25)
	_switching = false
