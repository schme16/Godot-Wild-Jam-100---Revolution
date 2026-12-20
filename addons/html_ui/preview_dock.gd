@tool
extends VBoxContainer
## Draws the selected .html file with an HtmlView.

var _path := ""
var _view: Control
var _label: Label


func _init() -> void:
	custom_minimum_size = Vector2(0, 240)

	var bar := HBoxContainer.new()
	add_child(bar)
	_label = Label.new()
	_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_label.clip_text = true
	bar.add_child(_label)
	var reload := Button.new()
	reload.text = "Reload"
	reload.pressed.connect(_load_page)
	bar.add_child(reload)

	# The script names no extension class, so it parses without the library
	if not ClassDB.class_exists("HtmlView"):
		_label.text = "The HTML UI library is not loaded, so there is no preview. See the Output panel."
		reload.disabled = true
		return

	_label.text = "Select an .html file to preview it."
	_view = ClassDB.instantiate("HtmlView")
	_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_view.clip_contents = true
	add_child(_view)


func show_page(path: String) -> void:
	_path = path
	_load_page()


func on_resource_saved(resource: Resource) -> void:
	# A saved stylesheet or component can change the page too
	if resource.resource_path.get_extension().to_lower() in ["html", "css"]:
		_load_page()


func _load_page() -> void:
	if _view == null or _path.is_empty():
		return
	_label.text = _path
	var page := ResourceLoader.load(_path, "", ResourceLoader.CACHE_MODE_REPLACE)
	if page == null:
		_label.text = "Cannot load " + _path
	_view.set("document", page)
