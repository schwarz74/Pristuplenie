class_name PauseMenu
extends Control
## In-game Pause Menu (ESC) — runs even while the SceneTree is paused.
## Gameplay & Video Settings (including PS2 Filter, Resolution & Window Mode)
## live in their dedicated Main Menu screens.

signal resume_requested()
signal restart_requested()
signal main_menu_requested()

var _sens_label: Label
var _master_label: Label
var _music_label: Label
var _fx_label: Label
var _btn_restart: Button
var _btn_menu: Button


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("pause"):
		resume_requested.emit()
		get_viewport().set_input_as_handled()


func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.03, 0.04, 0.68)
	add_child(dim)

	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -215.0
	panel.offset_right = 215.0
	panel.offset_top = -275.0
	panel.offset_bottom = 275.0
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.09, 0.10, 0.95)
	style.border_color = Color(0.68, 0.56, 0.32)
	style.set_border_width_all(2)
	style.content_margin_left = 24.0
	style.content_margin_right = 24.0
	style.content_margin_top = 20.0
	style.content_margin_bottom = 20.0
	panel.add_theme_stylebox_override("panel", style)
	add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	panel.add_child(vbox)

	var title := Label.new()
	title.text = "PAUSED — PRISTUPLENIE"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", GameState.get_title_font())
	title.add_theme_font_size_override("font_size", 26)
	title.modulate = Color(1.0, 0.84, 0.38)
	vbox.add_child(title)

	var btn_resume := Button.new()
	btn_resume.text = "RESUME MATCH"
	btn_resume.custom_minimum_size = Vector2(0.0, 38.0)
	btn_resume.pressed.connect(func() -> void: resume_requested.emit())
	vbox.add_child(btn_resume)

	_sens_label = Label.new()
	_sens_label.text = "Mouse Sensitivity: %.1f" % (GameState.mouse_sensitivity * 1000.0)
	vbox.add_child(_sens_label)

	var slider := HSlider.new()
	slider.min_value = 0.8
	slider.max_value = 6.0
	slider.step = 0.2
	slider.value = GameState.mouse_sensitivity * 1000.0
	slider.value_changed.connect(func(v: float) -> void:
		GameState.mouse_sensitivity = v / 1000.0
		GameState.save_user_settings()
		_sens_label.text = "Mouse Sensitivity: %.1f" % v
	)
	vbox.add_child(slider)

	_master_label = Label.new()
	_master_label.text = "Master Volume: %.0f%%" % (GameState.master_volume * 100.0)
	vbox.add_child(_master_label)

	var master_slider := HSlider.new()
	master_slider.min_value = 0.0
	master_slider.max_value = 100.0
	master_slider.step = 1.0
	master_slider.value = GameState.master_volume * 100.0
	master_slider.value_changed.connect(func(v: float) -> void:
		GameState.master_volume = v / 100.0
		GameState.apply_audio_settings()
		GameState.save_user_settings()
		_master_label.text = "Master Volume: %.0f%%" % v
	)
	vbox.add_child(master_slider)

	_music_label = Label.new()
	_music_label.text = "Music Volume: %.0f%%" % (GameState.music_volume * 100.0)
	vbox.add_child(_music_label)

	var music_slider := HSlider.new()
	music_slider.min_value = 0.0
	music_slider.max_value = 100.0
	music_slider.step = 1.0
	music_slider.value = GameState.music_volume * 100.0
	music_slider.value_changed.connect(func(v: float) -> void:
		GameState.music_volume = v / 100.0
		GameState.apply_audio_settings()
		GameState.save_user_settings()
		_music_label.text = "Music Volume: %.0f%%" % v
	)
	vbox.add_child(music_slider)

	_fx_label = Label.new()
	_fx_label.text = "FX Volume: %.0f%%" % (GameState.fx_volume * 100.0)
	vbox.add_child(_fx_label)

	var fx_slider := HSlider.new()
	fx_slider.min_value = 0.0
	fx_slider.max_value = 100.0
	fx_slider.step = 1.0
	fx_slider.value = GameState.fx_volume * 100.0
	fx_slider.value_changed.connect(func(v: float) -> void:
		GameState.fx_volume = v / 100.0
		GameState.apply_audio_settings()
		GameState.save_user_settings()
		_fx_label.text = "FX Volume: %.0f%%" % v
	)
	vbox.add_child(fx_slider)

	var note := Label.new()
	note.text = "Gameplay, Video & Keybind settings are configured in the Main Menu."
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_theme_font_size_override("font_size", 11)
	note.modulate = Color(0.68, 0.70, 0.68)
	vbox.add_child(note)

	_btn_restart = Button.new()
	_btn_restart.text = "RESTART MATCH"
	_btn_restart.custom_minimum_size = Vector2(0.0, 36.0)
	_btn_restart.visible = NetworkManager.is_host()
	_btn_restart.pressed.connect(func() -> void: restart_requested.emit())
	vbox.add_child(_btn_restart)

	_btn_menu = Button.new()
	_btn_menu.text = "LEAVE LAN MATCH" if NetworkManager.is_online() else "MAIN MENU"
	_btn_menu.custom_minimum_size = Vector2(0.0, 36.0)
	_btn_menu.pressed.connect(func() -> void: main_menu_requested.emit())
	vbox.add_child(_btn_menu)
