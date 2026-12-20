
extends SubViewportContainer

var browser_open := false

var browser_ui: Control
var tabs: Array[Dictionary] = []
var active_tab := 0

var tab_bar: HBoxContainer
var address_bar: LineEdit
var page: VBoxContainer
var page_title: Label

var sites: Dictionary = {}

func _load_sites() -> void:
	var file := FileAccess.open("res://Scripts/Pc_Apps/data/sites.json", FileAccess.READ)
	if file == null:
		push_warning("Nu pot deschide res://data/sites.json")
		return
	var parsed = JSON.parse_string(file.get_as_text())
	if parsed is Dictionary:
		sites = parsed
		print("datele au fost parsed cu succes")

func _ready() -> void:
	hide()
	browser_open = false
	_build_browser()
	navigate_requested.connect(_navigate)
	#download_requested.connect(_on_download_requested)
	#orm_submitted.connect(_on_form_submitted)


func open_browser() -> void:
	browser_open = true
	show()


func close_browser() -> void:
	browser_open = false
	hide()


func is_browser_open() -> bool:
	return browser_open


func _build_browser() -> void:
	_load_sites()
	var viewport = $browser_SubViewport

	browser_ui = Control.new()
	browser_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	viewport.add_child(browser_ui)

	var main = VBoxContainer.new()
	main.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	main.add_theme_constant_override("separation", 0)
	browser_ui.add_child(main)

	# TAB BAR
	var tabs_panel = PanelContainer.new()
	tabs_panel.custom_minimum_size.y = 42
	tabs_panel.add_theme_stylebox_override(
		"panel", _style(Color("#202124"))
	)
	main.add_child(tabs_panel)

	tab_bar = HBoxContainer.new()
	tab_bar.add_theme_constant_override("separation", 5)
	tabs_panel.add_child(tab_bar)

	# TOOLBAR
	var toolbar = PanelContainer.new()
	toolbar.custom_minimum_size.y = 52
	toolbar.add_theme_stylebox_override(
		"panel", _style(Color("#303134"))
	)
	main.add_child(toolbar)

	var tools = HBoxContainer.new()
	tools.add_theme_constant_override("separation", 7)
	toolbar.add_child(tools)

	_add_button(tools, "←", _go_back)
	_add_button(tools, "→", _go_forward)
	_add_button(tools, "↻", _refresh)
	_add_button(tools, "⌂", _go_home)

	address_bar = LineEdit.new()
	address_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	address_bar.placeholder_text = "Search or enter address"
	address_bar.custom_minimum_size.y = 35
	var address_normal = _style(Color("#3a3a3a"), 6)
	var address_focus = _style(Color("#505050"), 6)

	address_bar.add_theme_stylebox_override("normal", address_normal)
	address_bar.add_theme_stylebox_override("focus", address_focus)
	address_bar.add_theme_color_override("font_color", Color.WHITE)
	address_bar.add_theme_color_override("font_placeholder_color", Color("#b0b0b0"))
	address_bar.text_submitted.connect(_on_address_submitted)
	
	tools.add_child(address_bar)

	_add_button(tools, "Go", _submit_address)

	# WEBPAGE AREA
	var page_scroll = ScrollContainer.new()
	page_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page_scroll.add_theme_stylebox_override(
		"panel", _style(Color.WHITE)
	)
	main.add_child(page_scroll)

	page = VBoxContainer.new()
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	#page.add_theme_constant_override("separation", 15)
	page.add_theme_stylebox_override(
		"panel", _style(Color.WHITE)
	)
	page.add_theme_constant_override("margin_left", 30)
	page.add_theme_constant_override("margin_right", 30)
	page.add_theme_constant_override("margin_top", 20)
	page.add_theme_constant_override("margin_bottom", 20)
	page.add_theme_color_override("font_color", Color.BLACK)
	page_scroll.add_child(page)

	_create_tab("New Tab")


func _style(color: Color, radius: int = 0) -> StyleBoxFlat:
	var s = StyleBoxFlat.new()
	s.bg_color = color
	s.corner_radius_top_left = radius
	s.corner_radius_top_right = radius
	s.corner_radius_bottom_left = radius
	s.corner_radius_bottom_right = radius
	return s


func _add_button(parent: Control, caption: String, action: Callable) -> void:
	var b = Button.new()
	b.text = caption
	b.custom_minimum_size = Vector2(38, 34)
	b.add_theme_stylebox_override(
		"normal", _style(Color("#303134"), 8)
	)
	b.add_theme_stylebox_override(
		"hover", _style(Color("#505258"), 8)
	)
	b.add_theme_color_override("font_color", Color.WHITE)
	b.pressed.connect(action)
	parent.add_child(b)


# TABS

func _create_tab(url: String) -> void:
	tabs.append({
		"url": url,
		"history": [url],
		"history_index": 0
	})
	active_tab = tabs.size() - 1
	_refresh_tabs()
	_load_page(url)


func _refresh_tabs() -> void:
	for child in tab_bar.get_children():
		child.queue_free()

	for i in range(tabs.size()):
		var tab_button = Button.new()
		tab_button.text = "Tab %d  ×" % (i + 1)
		tab_button.custom_minimum_size = Vector2(115, 35)
		tab_button.pressed.connect(_select_tab.bind(i))
		tab_bar.add_child(tab_button)

	var add_tab = Button.new()
	add_tab.text = "+"
	add_tab.custom_minimum_size = Vector2(35, 35)
	add_tab.pressed.connect(_new_tab)
	tab_bar.add_child(add_tab)


func _new_tab() -> void:
	_create_tab("New Tab")


func _select_tab(index: int) -> void:
	if index >= 0 and index < tabs.size():
		active_tab = index
		_refresh_tabs()
		_load_page(tabs[index]["url"])


# NAVIGATION

func _on_address_submitted(value: String) -> void:
	_navigate(value)


func _submit_address() -> void:
	_navigate(address_bar.text)


func _navigate(value: String) -> void:
	var destination = value.strip_edges()

	if destination.is_empty():
		return

	#if destination.begins_with("search://"):
		#destination = destination.trim_prefix("search://")

	if destination == "New Tab":
		_go_home()
		return

	#if destination.contains(" ") or not destination.contains("."):
		#destination = "search://" + destination
	#elif not destination.begins_with("http://") and not destination.begins_with("https://"):
		#destination = "https://" + destination

	var history: Array = tabs[active_tab]["history"]
	var history_index: int = tabs[active_tab]["history_index"]

	history.resize(history_index + 1)
	history.append(destination)

	tabs[active_tab]["history"] = history
	tabs[active_tab]["history_index"] = history.size() - 1
	tabs[active_tab]["url"] = destination

	_load_page(destination)


func _go_back() -> void:
	var index: int = tabs[active_tab]["history_index"]

	if index > 0:
		index -= 1
		tabs[active_tab]["history_index"] = index
		_load_page(tabs[active_tab]["history"][index])


func _go_forward() -> void:
	var history: Array = tabs[active_tab]["history"]
	var index: int = tabs[active_tab]["history_index"]

	if index < history.size() - 1:
		index += 1
		tabs[active_tab]["history_index"] = index
		_load_page(history[index])


func _refresh() -> void:
	_load_page(tabs[active_tab]["url"])


func _go_home() -> void:
	var destination = "New Tab"

	var history: Array = tabs[active_tab]["history"]
	var history_index: int = tabs[active_tab]["history_index"]

	history.resize(history_index + 1)
	history.append(destination)

	tabs[active_tab]["history"] = history
	tabs[active_tab]["history_index"] = history.size() - 1
	tabs[active_tab]["url"] = destination

	_load_page(destination)


# PAGE DISPLAY

func _load_page(url: String) -> void:
	#if url.begins_with("search://"):
		#address_bar.text = url.trim_prefix("search://")
	if url == "New Tab":
		address_bar.text = ""
	else:
		address_bar.text = url

	for child in page.get_children():
		child.queue_free()

	if url == "New Tab" or url == "":
		_show_homepage()
	elif url.begins_with("https://"):
		_show_search_page(url)
	#else:
		#_show_website_page(url)


func _show_homepage() -> void:
	var spacer = Control.new()
	spacer.custom_minimum_size.y = 35
	page.add_child(spacer)

	var title = Label.new()
	title.text = "Super Secret Browser"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 42)
	title.add_theme_color_override("font_color", Color("000103ff"))
	page.add_child(title)

	var subtitle = Label.new()
	subtitle.text = "Search the web"
	subtitle.add_theme_color_override("font_color", Color("#666666"))
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	page.add_child(subtitle)

	var websites = [
		["meow", "https://purr-archive.local"],
		["website 2", "https://site2.local"],
		["website 3", "https://site3.local"],
		["website 4", "https://site4.local"],
		["website 5", "https://site5.local"]
	]

	var list = VBoxContainer.new()
	list.add_theme_constant_override("separation", 12)
	list.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	page.add_child(list)

	for website in websites:
		var link = LinkButton.new()
		link.text = website[0]
		link.add_theme_font_size_override("font_size", 22)
		link.add_theme_color_override("font_color", Color("#1a73e8"))
		link.add_theme_color_override("font_hover_color", Color("#174ea6"))
		link.underline = LinkButton.UNDERLINE_MODE_ON_HOVER
		link.pressed.connect(_navigate.bind(website[1]))
		list.add_child(link)


func _show_search_page(query: String) -> void:
	if sites.has(query):
		var site_data: Dictionary = sites[query]
		_render_blocks(site_data.get("blocks", []))
	else:
		print("la functia _show_search_page dictionaru sites nu are ")
		print(query)
		print("\n")
	
	#var title = Label.new()
	#title.text = "Search results for: " + query
	#title.add_theme_font_size_override("font_size", 27)
	#title.add_theme_color_override("font_color", Color.BLACK)
	#page.add_child(title)
	

	#var info = Label.new()
	#info.text = "This is a simulated search page.\nConnect a web browser integration to load real search results."
	#info.add_theme_color_override("font_color", Color("#444444"))
	#page.add_child(info)


func _show_website_page(url: String) -> void:
	var title = Label.new()
	title.text = url
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", Color("#202124"))
	page.add_child(title)

	var info = Label.new()
	info.text = "Website address:\n" + url + "\n\nThis browser currently displays simulated pages.\nReal website rendering requires a WebView integration."
	info.add_theme_color_override("font_color", Color("#444444"))
	page.add_child(info)


signal navigate_requested(url: String)
signal download_requested(file_id: String)
signal form_submitted(form_id: String, value: String, action: String)

const PALETTE := {
	"black": Color("#000000"),
	"white": Color("#ffffff"),
	"red": Color("#e53935"),
	"green": Color("#43a047"),
	"blue": Color("#1e88e5"),
	"yellow": Color("#fdd835"),
	"orange": Color("#fb8c00"),
	"purple": Color("#8e24aa"),
	"gray": Color("#757575"),
	"cyan": Color("#00acc1"),
}

func _parse_color(raw_color: String) -> Color:
	var key := raw_color.strip_edges().to_lower()
	if PALETTE.has(key):
		return PALETTE[key]
	push_warning("Unknown color in JSON: " + raw_color)
	return Color()

func _render_blocks(blocks: Array) -> void:
	for raw_block in blocks:
		if not (raw_block is Dictionary):
			continue

		var block: Dictionary = raw_block
		var block_type: String = str(block.get("type", ""))
		var color = _parse_color(str(block.get("color", "black")))
		match block_type:
			"spacer":
				_add_spacer(float(block.get("height", 20.0)))
			"heading":
				_add_heading(
					str(block.get("text", "")),
					int(block.get("size", 24)),
					str(block.get("align", "left")),
					color
				)
			"text":
				_add_text(
					str(block.get("text", "")),
					str(block.get("align", "left")),
					color
				)
			"text":
				_add_text(
					str(block.get("text", "")),
					str(block.get("align", "left")),
					color
				)
			"links":
				_add_links(
					block.get("items", []),
					str(block.get("align", "left"))
				)
			"link":
				_add_link(
					str(block.get("label", "Open")),
					str(block.get("target", ""))
				)
			"download":
				_add_download(
					str(block.get("label", "file")),
					str(block.get("file_id", ""))
				)
			"form":
				_add_form(
					str(block.get("id", "")),
					str(block.get("placeholder", "")),
					str(block.get("button", "Submit")),
					str(block.get("action", ""))
				)
			"image":
				_add_image(
					str(block.get("path","")),
					str(block.get("align",""))
				)
			_:
				push_warning("Unknown block type: " + block_type)


func _parse_align(align_name: String) -> HorizontalAlignment:
	match align_name.to_lower():
		"center":
			return HORIZONTAL_ALIGNMENT_CENTER
		"right":
			return HORIZONTAL_ALIGNMENT_RIGHT
		_:
			return HORIZONTAL_ALIGNMENT_LEFT


func _add_spacer(height: float) -> void:
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0.0, height)
	page.add_child(spacer)


func _add_heading(text: String, font_size: int, align: String, color: Color) -> void:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = _parse_align(align)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	page.add_child(label)


func _add_text(bbcode: String, align: String, color: Color) -> void:
	var rtl := RichTextLabel.new()
	rtl.bbcode_enabled = true
	rtl.fit_content = true
	rtl.scroll_active = false
	rtl.selection_enabled = true
	var content := "[color=#%s]%s[/color]" % [color.to_html(false), bbcode]
	match _parse_align(align):
		HORIZONTAL_ALIGNMENT_CENTER:
			content = "[center]" + content + "[/center]"
		HORIZONTAL_ALIGNMENT_RIGHT:
			content = "[right]" + content + "[/right]"

	rtl.text = content
	rtl.meta_clicked.connect(func(meta): navigate_requested.emit(str(meta)))
	page.add_child(rtl)


func _add_links(items: Variant, align: String) -> void:
	if not (items is Array):
		return

	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 12)

	match _parse_align(align):
		HORIZONTAL_ALIGNMENT_CENTER:
			list.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		HORIZONTAL_ALIGNMENT_RIGHT:
			list.size_flags_horizontal = Control.SIZE_SHRINK_END
		_:
			list.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN

	for item in items:
		if not (item is Dictionary):
			continue
		var link := LinkButton.new()
		link.text = str(item.get("label", "Link"))
		link.add_theme_font_size_override("font_size", 22)
		link.add_theme_color_override("font_color", Color("#1a73e8"))
		link.add_theme_color_override("font_hover_color", Color("#174ea6"))
		link.underline = LinkButton.UNDERLINE_MODE_ON_HOVER
		var target := str(item.get("target", ""))
		link.pressed.connect(func(): navigate_requested.emit(target))
		list.add_child(link)

	page.add_child(list)


func _add_link(label_text: String, target: String) -> void:
	var btn := Button.new()
	btn.text = label_text
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.pressed.connect(func(): navigate_requested.emit(target))
	page.add_child(btn)


func _add_download(label_text: String, file_id: String) -> void:
	var btn := Button.new()
	btn.text = "Download: " + label_text
	btn.pressed.connect(func(): download_requested.emit(file_id))
	page.add_child(btn)


func _add_form(form_id: String, placeholder: String, button_text: String, action: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)

	var input := LineEdit.new()
	input.placeholder_text = placeholder
	input.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var submit := Button.new()
	submit.text = button_text

	submit.pressed.connect(func(): form_submitted.emit(form_id, input.text, action))
	input.text_submitted.connect(func(val: String): form_submitted.emit(form_id, val, action))

	row.add_child(input)
	row.add_child(submit)
	page.add_child(row)
func _add_image(path:String,align:String)-> void:
	var texture := load(path) as Texture2D
	if texture == null:
		print("textura nu s-a incarcat bine")
		return
	var rect := TextureRect.new()
	rect.texture = texture
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var actual_width_used = $browser_SubViewport.size.x*0.35
	var actual_height_used = $browser_SubViewport.size.y*0.35
	rect.custom_minimum_size = Vector2(actual_width_used,actual_height_used)
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	match _parse_align(align):
		HORIZONTAL_ALIGNMENT_CENTER:
			rect.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		HORIZONTAL_ALIGNMENT_RIGHT:
			rect.size_flags_horizontal = Control.SIZE_SHRINK_END
		_:
			rect.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	
	page.add_child(rect)
