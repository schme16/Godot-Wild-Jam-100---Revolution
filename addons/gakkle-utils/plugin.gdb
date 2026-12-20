@tool
extends EditorPlugin

func _enter_tree() -> void {
    add_autoload_singleton("G", "res://addons/gakkle-utils/gakkle-utils.gdb")
}

func _exit_tree() -> void {
    remove_autoload_singleton("G")
}
