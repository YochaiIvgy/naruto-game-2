extends RefCounted

const NAMES := {
	"2nrt": "Naruto Uzumaki", "2ssk": "Sasuke Uchiha", "2skr": "Sakura Haruno",
	"2kks": "Kakashi Hatake", "2fou": "Minato Namikaze", "2jry": "Jiraiya",
	"2tnd": "Tsunade", "2orc": "Orochimaru", "2gar": "Gaara", "2roc": "Rock Lee",
	"2nej": "Neji Hyuga", "2hnt": "Hinata Hyuga", "2guy": "Might Guy",
	"2itc": "Itachi Uchiha", "2ksm": "Kisame Hoshigaki", "2ddr": "Deidara",
	"2hdn": "Hidan", "2tob": "Tobi", "2pea": "Pain", "2klb": "Killer Bee",
	"2kbt": "Kabuto Yakushi", "2sgt": "Suigetsu Hozuki", "3mfn": "Mifune",
	"9ind": "Indra Otsutsuki", "2nrv": "Naruto · Nine-Tails", "2ssv": "Sasuke · Curse Mark",
	"3mnt": "Minato - Alternate", "op_luffy": "Monkey D. Luffy", "op_law": "Trafalgar Law", "op_sabo": "Sabo",
	"op_shanks": "Shanks", "op_katakuri": "Charlotte Katakuri", "op_fujitora": "Fujitora",
	"op_kuma": "Bartholomew Kuma", "op_burgess": "Jesus Burgess", "op_shiki": "Shiki",
	"op_karasu": "Karasu", "op_koby": "Koby", "op_chopper": "Tony Tony Chopper",
	"original": "Lanternfall hero"
}

static func model_path(code: String) -> String:
	if code == "original": return "res://assets/standin.glb"
	if code == "2nrt": return "res://assets/2nrt.glb"
	return "res://assets/roster/%s.glb" % code


static func picker(player: Player, menu: VBoxContainer) -> void:
	var open := Button.new()
	open.text = "Character   /   " + NAMES[player.rig.code]
	open.custom_minimum_size.y = 44
	menu.add_child(open)
	var panel := PanelContainer.new()
	menu.get_parent().add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.offset_left = -490
	panel.offset_right = 490
	panel.offset_top = -344
	panel.offset_bottom = 344
	panel.hide()
	var stack := VBoxContainer.new()
	panel.add_child(stack)
	var back := Button.new()
	back.text = "‹   Back to pause menu"
	back.custom_minimum_size.y = 48
	stack.add_child(back)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	stack.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(grid)
	var buttons := {}
	var group := ButtonGroup.new()
	var close := func() -> void:
		panel.hide()
		menu.show()
		open.grab_focus()
	back.pressed.connect(close)
	for id: String in NAMES:
		var b := Button.new()
		b.text = NAMES[id]
		b.toggle_mode = true
		b.button_group = group
		b.custom_minimum_size = Vector2(220, 76)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_color_override("font_pressed_color", Color("ffcd74"))
		var icon_id: String = {"2nrv":"2nrt", "2ssv":"2ssk", "3mnt":"2fou"}.get(id, id)
		if id != "original":
			b.icon = load("res://assets/roster/icon_%s.png" % icon_id)
			b.expand_icon = true
			b.add_theme_constant_override("icon_max_width", 62)
		grid.add_child(b)
		buttons[id] = b
		b.pressed.connect(func() -> void:
			if player.rig.code != id: player.choose_character(id)
			open.text = "Character   /   " + NAMES[player.rig.code]
			close.call())
	open.pressed.connect(func() -> void:
		menu.hide()
		panel.show()
		var selected: Button = buttons[player.rig.code]
		selected.button_pressed = true
		selected.grab_focus())
