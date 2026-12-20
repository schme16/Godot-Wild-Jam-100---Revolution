extends Node

//an easy to grab delta time
@export var delta: float

//The list of cancellable tweens
var tweens: Dictionary[Variant, Variant] = {}

//The list of currently cancelled tweens
var tween_was_cancelled: Dictionary[Variant, Variant] = {}

var event_debug: bool = false

var events_lookup: Dictionary[Variant, Variant] = {}

//The default ease direction
var _ease: Tween.EaseType = Tween.EaseType.EASE_IN_OUT

//The default ease tyle
var _type: Tween.TransitionType = Tween.TransitionType.TRANS_BACK

///# Funcs ###

func _process(_delta: float) -> void {
    delta = _delta
}

//Allows you to await by X ms (pausable ones stop counting while the game is paused)
func wait(milliseconds: float, pausable: bool = false) -> void {
    await get_tree().create_timer(milliseconds / 1000, !pausable).timeout
}

//allows you to delay an action by one process frame
func wait_frame() -> void {
    await get_tree().process_frame
}

///Cancels a tween, if it exists
func cancel_tween(id: String = "") {
    //Was an id given
    if id != "" {
        //Does that tween exist?
        if tweens.has(id) {
            //hShorthand the tween
            var tween = tweens[id]

            //stop it
            tween.stop()

            //remove it from the list
            tweens.erase(id)

            //mark it as cancelled
            tween_was_cancelled[id] = true

            //wait a single frame (ensures the cancellation has a chance to bubble)
            await wait_frame()

            //kill the tween entirely
            tween.kill()
        }
    }
}

func cleanup_tween(id, tween) {
    tween.kill()
    if id != "" {
        tweens.erase(id)
    }
}

///Shorthands the tween creation process, and globalises a way to cancel them, and makes them awaitable,
///not expected to be called directly, but you totally can for custom properties
func tweener(
    property: String,
    node: Variant,
    end: Variant,
    duration: float = 0,
    id: String = "",
    easeing: Tween.EaseType = _ease,
    type: Tween.TransitionType = _type,
) {
    //Cancel any ongoing tween with this id
    if id != "" && tweens.has(id) { cancel_tween(id) }

    //If we aren't at the end point use full duration, otherwise just 0s duration
    var _duration: float = duration / 1000 if node.get_indexed(property) != end else 0.0

    //Create a new tween
    var tween: Tween = create_tween()

    //Set the easing type (in, out, in+out)
    tween.set_ease(easeing)

    //set the transition type (linear, quad, back, etc)
    tween.set_trans(type)

    //Set the tween data, and start the tween
    tween.tween_property(node, property, end, _duration)

    //Set the callback for when the tween ends
    tween.tween_callback(cleanup_tween.bind(id, tween))

    if id != "" {
        //Add this tween to the tweens list
        tweens.set(id, tween)
    }

    //while the tween is still running
    while tween.is_running() {
        //wait a frame,
        await wait_frame()
    }

    //shorthand the cancellation state
    var was_cancelled = tween_was_cancelled.has(id)

    //Remove this tweens id
    tween_was_cancelled.erase(id)

    //return the cancellation status
    return was_cancelled
}

///Translates a node to a specified end point (Vector2/Vector3), can be awaited - returns bool true if cancelled
func translate(
    node: Variant,
    end: Variant,
    duration: float = 0,
    id: String = "",
    easeing: Tween.EaseType = _ease,
    type: Tween.TransitionType = _type,
) {
    return await tweener("position", node, end, duration, id, easeing, type)
}

///Rotates a node to a specified end point (Vector2/Vector3), can be awaited - returns bool true if cancelled
func rotate(
    node: Variant,
    end: Variant,
    duration: float = 0,
    id: String = "",
    easeing: Tween.EaseType = _ease,
    type: Tween.TransitionType = _type,
) {
    return await tweener("rotation", node, end, duration, id, easeing, type)
}

///Scales a node to a specified end point (Vector2/Vector3), can be awaited - returns bool true if cancelled
func scale(
    node: Variant,
    end: Variant,
    duration: float = 0,
    id: String = "",
    easeing: Tween.EaseType = _ease,
    type: Tween.TransitionType = _type,
) {
    return await tweener("scale", node, end, duration, id, easeing, type)
}

///Listen to a fireable event
func listen(event_name: String, event_function: Callable, fire_once: bool = false) {
    //Event name not set
    if !events_lookup.has(event_name) {
        //Set it to an empty dict
        events_lookup[event_name] = {}
    }

    //Get the id
    var id = randi()

    //set the function to the event name uner its id
    events_lookup[event_name][id] = { "func": event_function, "fire_once": fire_once }

    //hand back the id
    return id
}

/// Stop listening to an event
func unlisten(event_name: String, event_id: int) {
    //Does the even name, and event id exist and are set?
    if events_lookup.has(event_name) && events_lookup[event_name].has(event_id) {
        //Delete the function from the dict
        if events_lookup.has(event_name) && events_lookup[event_name].has(event_id) {
            events_lookup[event_name].erase(event_id)
        }
    }

    //Missing the event name?
    else if !events_lookup.has(event_name) {
        //log the error
        print("Unlisten error - No event called: ", event_name)
    }

    //Missing the event id?
    else if !events_lookup[event_name].has(event_id) {
        //log the error
        print("Unlisten error - No event id: ", event_id)
    }
}

///Fire all listeners for a given event name, with the specified data
func trigger(event_name: String, data: Dictionary) {
    var newData = data.duplicate(true)

    //Data wasn't specified?
    if !newData {
        //set it to an empty dict
        newData = {}
    }

    //Does the event name exist?
    if events_lookup.has(event_name) {
        //Go over all entries for that even name
        for key in events_lookup[event_name].keys() {
            //set the event id for this specific entry
            newData.event_id = key

            //call the event
            events_lookup[event_name][key].func.call(newData)
            if events_lookup[event_name][key].fire_once {
                unlisten(event_name, key)
            }
        }
    }

    //Event doesn't exist?
    else if event_debug {
        //log the error
        print("Invoke error - No event called: ", event_name)
    }
}

///Search a given nodes heirachy for an interaction node
func find_interaction_node_in_hierarchy(node) {
    // Check if this node has the script we're looking for
    if node && node.has_method("interaction") {
        return node
    }

    for child in node.get_children() {
        if child && child.has_method("interaction") {
            return child
        }
    }

    if node.owner != null {
        //wasn't in the children, try the parents
        for child in node.owner.get_children() {
            if child && child.has_method("interaction") {
                return child
            }
        }
    }

    // If we get here, we didn't find it
    return null
}

///Encodes a string to compressed gzip
func gzip_encode(text: String) {
    if text {
        var gzip: StreamPeerGZIP = StreamPeerGZIP.new()
        gzip.start_compression(true)
        gzip.put_data(text.to_utf8_buffer())

        //TODO: uncomment this when 4.5 stable is released, see:https://github.com/godotengine/godot/issues/97201
        gzip.finish()
        return gzip.get_data(gzip.get_available_bytes())[1]
    }

    return null
}

///Decodes gzip encopded string back to the original string, defaults to returning an empty stringifyied Dict
func gzip_decode(data, default = "{}") {
    if data {
        var gzip: StreamPeerGZIP = StreamPeerGZIP.new()
        gzip.start_decompression(true)
        gzip.put_data(data)

        //TODO: uncomment this when 4.5 stable is released, see:https://github.com/godotengine/godot/issues/97201
        //gzip.finish()
        return gzip.get_utf8_string(gzip.get_available_bytes())
    } else {
        return default
    }
}

///Save's some json to disk
func save_json(filename: String, data: Dictionary) {
    return FileAccess.open("user://%s.json" % filename, FileAccess.WRITE).store_string(
        JSON.stringify(JSON.from_native(data)),
    )
}

///Loads some json from the disk
func load_json(filename: String, default: Dictionary = {}) -> Dictionary {
    if FileAccess.file_exists("user://%s.json" % filename) {
        var data = JSON.to_native(
            JSON.parse_string(
                FileAccess.open("user://%s.json" % filename, FileAccess.READ).get_as_text(),
            ),
        )

        if data {
            for i in default {
                if !data.has(i) {
                    data[i] = default[i]
                }
            }
            return data
        } else {
            return default
        }
    } else {
        return default
    }
}

func load_data(path: String, default: Resource, directory: String = "user://") {
    var object = ResourceLoader.load(directory + path)

    if !object && default {
        return default
    } else {
        return object
    }
}

func save_data(object: Resource, path: String, directory: String = "user://") {
    return ResourceSaver.save(object, directory + path)
}

func play_sfx_3d(sfx: AudioStream, global_pos: Vector3 = Vector3.ZERO, parent: Node = self) {
    var audio_player = AudioStreamPlayer3D.new()

    play_sfx(audio_player, sfx, global_pos, parent)
}

func play_sfx_2d(sfx: AudioStream, global_pos: Vector2 = Vector2.ZERO, parent: Node = self) {
    var audio_player = AudioStreamPlayer2D.new()
    play_sfx(audio_player, sfx, global_pos, parent)
}

func play_sfx(audio_player, sfx: AudioStream, global_pos, parent) {
    audio_player.stream = sfx
    audio_player.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_SQUARE_DISTANCE
    audio_player.autoplay = true
    parent.add_child(audio_player)
    audio_player.global_position = global_pos
    audio_player.play()
    await G.wait(sfx.get_length() * 1000)
    audio_player.queue_free()
}
