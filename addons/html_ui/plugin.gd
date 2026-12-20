@tool
extends EditorPlugin
## The editor side of the HTML UI extension. Loads without the library: the panel then says so.

const ExportPlugin := preload("export_plugin.gd")
const PreviewDock := preload("preview_dock.gd")

var _export_plugin: EditorExportPlugin
var _dock: EditorDock
var _preview: PreviewDock


func _enter_tree() -> void:
	_export_plugin = ExportPlugin.new()
	add_export_plugin(_export_plugin)

	_preview = PreviewDock.new()
	_dock = EditorDock.new()
	_dock.title = "HTML Preview"
	_dock.default_slot = EditorDock.DOCK_SLOT_BOTTOM
	_dock.add_child(_preview)
	add_dock(_dock)

	resource_saved.connect(_preview.on_resource_saved)


func _exit_tree() -> void:
	resource_saved.disconnect(_preview.on_resource_saved)
	remove_export_plugin(_export_plugin)
	_export_plugin = null
	remove_dock(_dock)
	_dock.queue_free()
	_dock = null


# Only pages, and only with the library loaded (the class does not exist without it)
func _handles(object: Object) -> bool:
	return object is Resource and object.get_class() == "HtmlDocument"


func _edit(object: Object) -> void:
	if object == null:
		return
	_preview.show_page((object as Resource).resource_path)
	_dock.make_visible()
