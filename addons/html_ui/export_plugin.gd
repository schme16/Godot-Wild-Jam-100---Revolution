@tool
extends EditorExportPlugin
## What the fork's export does for pages, for stock (modules/html_ui/editor/html_ui_export_plugin.cpp):
##  - an .svg a page names is drawn from its source at run time, so the source goes in beside the imported texture.
##    `html_ui/export/svg_files`: 0 = those the pages name, 1 = all, 2 = none.
##  - .html and .css are resources while the library is loaded, and "export all resources" takes them as they are.
##    Without the library the editor does not know them, so they are added here.
## Not done on stock: the shader bake of HtmlView's own shaders, and the DevTools token.

const PAGE_EXTENSIONS: Array[String] = ["html", "css"]
## What ends a file name in a page: quotes, brackets, separators and white space.
const DELIMITERS := "\"'()=,<> \t\n\r;{}"

var _mode := 0
var _added: Dictionary[String, bool] = {}


func _get_name() -> String:
	return "HtmlUI"


func _export_begin(_features: PackedStringArray, _is_debug: bool, _path: String, _flags: int) -> void:
	_added.clear()
	_mode = ProjectSettings.get_setting("html_ui/export/svg_files", 0)

	if "html" in ResourceLoader.get_recognized_extensions_for_type("HtmlDocument"):
		return
	push_warning("HTML UI: the library is not loaded. Adding the .html and .css files to the export as they are.")
	for path in _find_pages("res://"):
		add_file(path, FileAccess.get_file_as_bytes(path), false)
		_add_svgs(path)


func _export_file(path: String, _type: String, _features: PackedStringArray) -> void:
	var extension := path.get_extension().to_lower()
	if _mode == 1 and extension == "svg":
		_add_source(path)
	elif extension in PAGE_EXTENSIONS:
		_add_svgs(path)


func _add_svgs(page: String) -> void:
	if _mode != 0:
		return
	for svg in find_svg_references(FileAccess.get_file_as_string(page), page.get_base_dir()):
		_add_source(svg)


func _add_source(path: String) -> void:
	if _added.has(path):
		return
	_added[path] = true
	var bytes := FileAccess.get_file_as_bytes(path)
	if not bytes.is_empty():
		add_file(path, bytes, false)


## The .svg files a page or stylesheet names, as paths that exist.
static func find_svg_references(text: String, base_dir: String) -> PackedStringArray:
	var found := PackedStringArray()
	var lower := text.to_lower()
	var from := 0
	while true:
		var at := lower.find(".svg", from)
		if at < 0:
			break
		from = at + 4
		# The name ends here: not .svgz or .svgfoo
		if from < lower.length() and not (DELIMITERS + "#?/").contains(lower[from]):
			continue
		var start := at
		while start > 0 and not DELIMITERS.contains(text[start - 1]):
			start -= 1
		var path := text.substr(start, from - start).strip_edges()
		if path.begins_with("data:") or path.begins_with("http:") or path.begins_with("https:") or path.begins_with("#"):
			continue
		if not path.contains("://"):
			path = "res://" + path.substr(1) if path.begins_with("/") else base_dir.path_join(path)
		path = path.simplify_path()
		if path.contains("://") and FileAccess.file_exists(path) and not found.has(path):
			found.append(path)
	return found


func _find_pages(dir: String) -> PackedStringArray:
	var pages := PackedStringArray()
	# .gdignore folders are not part of the project
	if FileAccess.file_exists(dir.path_join(".gdignore")):
		return pages
	for file in DirAccess.get_files_at(dir):
		if file.get_extension().to_lower() in PAGE_EXTENSIONS:
			pages.append(dir.path_join(file))
	for sub in DirAccess.get_directories_at(dir):
		if not sub.begins_with("."):
			pages.append_array(_find_pages(dir.path_join(sub)))
	return pages
