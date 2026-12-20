extends ForkNode2D

const Ghost := preload("res://scripts/ghost.gdb")

//Scene management
@export var scenes: Dictionary[String, PackedScene]
var transition: SceneTransition

var pauseMenu: Node
var optionsMenu: Node

//Game management
@export var ingredients: Array[Food] = [
    preload("uid://b31bdgpmif8d8"),  //Water
    preload("uid://b1mhebmm7c18h"),  //Apple
    preload("uid://d3v23f4ofsk1d"),  //Carrot
    preload("uid://nn5j4xl7lyv2"),  //Salt
    preload("uid://ct4cokprtiub8"),  //Corn
    preload("uid://c78fekstrs6ol"),  //Flour
    preload("uid://s2o3kyypfgiu"),  //Milk
    preload("uid://bdhswqa7f4jbm"),  //Potato
    preload("uid://dx20q20blxb8t"),  //Sugar
    preload("uid://u6mxtav5jq72"),  //Cream
    preload("uid://b7wc5a2n0dv6e"),  //Egg
    preload("uid://c0qbhglsgf7mq"),  //Bacon
    preload("uid://bh5ttr40wr683"),  //Bread
    preload("uid://dvjb5voyduqv6"),  //Butter
    preload("uid://q8tsm7l85db4"),  //Mould
    preload("uid://cl8rmlpadl04d"),  //Cheese

]
@export var meals: Array[Food] = [
    preload("uid://kgs8bu21iayy"),  //Apple juice
    preload("uid://di6d24v758a5q"),  //Saltwater
    preload("uid://dqyin8c6dtbs2"),  //Carrot juice
    preload("uid://7mod14rqvltm"),  //Lite Milk
    preload("uid://dgpshugypmrgk"),  //Plate of Snacks
    preload("uid://dw1aldfi03rol"),  //Salted Apple
    preload("uid://bgybljvsypbao"),  //Salted Carrot
    preload("uid://4ueeomtaoog2"),  //Apple Smoothie
    preload("uid://b5vve55s5rmep"),  //Carrot Smoothie
    preload("uid://l3gelfnurhn0"),  //Flat Bread
    preload("uid://c6ijwqi3jihum"),  //Poached Egg
    preload("uid://dvhc4ldwges55"),  //Apple Pie
    preload("uid://pk6faoftbyx1"),  //Carrot Cake
    preload("uid://b661e25nuxpl1"),  //Pancakes
    preload("uid://b35tfydg5ph8i"),  //Fried Egg
    preload("uid://ft6ogvdea8gc"),  //Mashed Potato
    preload("uid://dhmpx5qdb0qva"),  //Candy Corn
    preload("uid://brai4dt5yts5s"),  //Apple Fritter
    preload("uid://yqe1rk5wxwx8"),  //Scrambled Eggs
    preload("uid://binv3h4kq62tb"),  //Egg Noodles
    preload("uid://d1maxwdl77hi4"),  //Creamed Corn
    preload("uid://bvusbj8excf5j"),  //Ice Cream
    preload("uid://c30jreiksvakc"),  //Apple Loaf
    preload("uid://cc3b5gahm6nq4"),  //Carrot Loaf
    preload("uid://v1m0j0tfberd"),  //Salt Bread
    preload("uid://1g5nttqmhnls"),  //Beer
    preload("uid://cehvwk36w1f2x"),  //Apple Cider
    preload("uid://c7jh1isepnqnb"),  //Kiszona Marchewka (fermented carrots)
    preload("uid://cwew4omg20lja"),  //Bread Pudding
    preload("uid://ctdmgya2w2se"),  //Iced Bun
    preload("uid://dauh4pmlhfg01"),  //Bacon Shake
    preload("uid://c5yjte131pbax"),  //Yoghurt
    preload("uid://5mt1lvy6lsgt"),  //Baked Potato
    preload("uid://dag0ulswe0l36"),  //Toast
    preload("uid://dro3lj7idkm6l"),  //Eggy Toast
    preload("uid://buwpr0infrolw"),  //Corn Smut
    preload("uid://cbhgwjrg5y5lw"),  //Sourdough
    preload("uid://cac2xrt5ingcf"),  //Popcorn
    preload("uid://b5g83fe5qn80j"),  //Cultured Butter
    preload("uid://ce8guxp52qkt2"),  //Cheese Toastie
    preload("uid://cc7i6yln8maoh"),  //Exploded Egg
]

//Start with 5 smackeroos (or a big pile of them while testing)
@export var playerMoney: int = 500 if OS.is_debug_build() else 5

@export var playerInventory: Dictionary[Food, int] = {}

@export var purchasedMicrowaves: Array[bool] = [
    false,
    true,
    false,
    false,
    false,
    false,
]

//What the first extra microwave costs, and how much that goes up by each time
const microwavePrice := 15
const microwavePriceRise := 15

@export var unlockedMeals: Array[Food] = [
    preload("uid://kgs8bu21iayy"),
    preload("uid://dqyin8c6dtbs2"),
]

//The basic ingredients get added to this on load
@export var unlockedIngredients: Array[Food] = []

//Has Vortex shown them how everything works?
var isTrained := false

//How much food/money is still flying across the screen
var flying: Dictionary[Food, int] = {}
var flyingMoney := 0

//What's being dragged out of the inventory (or null)
var heldFood: Food

const mealsPerPage := 12
var mealPage := 0

const inventoryPerPage := 8
var inventoryPages := {"ingredients": 0, "meals": 0}

//The mouse cursors: the picture, and which of its pixels does the pointing
const cursorScale := 2
const cursors := {
    Input.CURSOR_ARROW: [preload("res://textures/cursor/cursor-normal.tres"), Vector2(3, 3)],
    Input.CURSOR_POINTING_HAND: [preload("res://textures/cursor/cursor-pointer.tres"), Vector2(7, 3)],
    Input.CURSOR_DRAG: [preload("res://textures/cursor/cursor-grab.tres"), Vector2(10, 10)],
    Input.CURSOR_CAN_DROP: [preload("res://textures/cursor/cursor-grabbing.tres"), Vector2(10, 10)],
    Input.CURSOR_FORBIDDEN: [preload("res://textures/cursor/cursor-forbidden.tres"), Vector2(10, 10)],
}

var music := AudioStreamPlayer.new()

var newGame: Dictionary

var sceneState: Dictionary = {}
var lastSave: Dictionary = {}

//How long an exploding egg stops everyone for in ms
const startleTime := 1200.0

signal changed
signal eggExploded

func _ready() -> void {

    //Keep running while paused, for the escape key and the music
    process_mode = Node.PROCESS_MODE_ALWAYS

    setCursors()

    //Leave out any food that hasn't been drawn yet
    ingredients.assign(ingredients.filter(func(food: Food) -> bool { return food.texture != null }))
    meals.assign(meals.filter(func(food: Food) -> bool { return food.texture != null }))

    unlockedIngredients.assign(ingredients.filter(func(food: Food) -> bool { return !food.advancedIngredient }))

    //Grab a copy of the starting state before anything changes it
    newGame = gameState()

    music.stream = preload("res://music/newmicrowave.ogg")
    music.stream.loop = true
    music.bus = "music"
    music.volume_db = -9
    add_child(music)
    music.play()

    autosave()
}

//Cursors don't scale with the game, so they get blown up here to stay chunky
func setCursors() {
    for shape: int in cursors {
        var picture: Image = cursors[shape][0].get_image()
        picture.resize(picture.get_width() * cursorScale, picture.get_height() * cursorScale, Image.INTERPOLATE_NEAREST)
        Input.set_custom_mouse_cursor(ImageTexture.create_from_image(picture), shape, cursors[shape][1] * cursorScale)
    }
}

func _notification(what: int) -> void {
    if (what == NOTIFICATION_WM_CLOSE_REQUEST) {
        saveGame()
    }

    //Dropping the last one removes it from the bar, so endDrag never gets called
    if (what == NOTIFICATION_DRAG_END) {
        Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    }
}

func purchaseIngredient(ingredient: Food, event: HtmlEvent=null) {

    //Not discovered yet? (HtmlView still runs on:click on disabled buttons)
    if (!unlockedIngredients.has(ingredient)) {
        return
    }

    if (playerMoney >= ingredient.cost) {
        play_audio_one_shot(preload("uid://dyigu76n04fpa"), "sfx")
        playerMoney -= ingredient.cost
        addToInventory(ingredient)
        changed.emit()

        if (event) {
            var icon := event.target.closest(".ingredient-slot").query_selector(".ingredient-icon")
            flyToInventory(ingredient, icon.get_bounding_rect().get_center())
        }
    }

}

//The more they've got, the more the next one costs (no matter which one it is)
func microwaveCost() -> int {

    //The first one was free
    var bought := purchasedMicrowaves.count(true) - 1
    return microwavePrice + microwavePriceRise * bought
}

func purchaseMicrowave(index: int) -> bool {
    if (purchasedMicrowaves[index] || playerMoney < microwaveCost()) {
        return false
    }

    playerMoney -= microwaveCost()
    purchasedMicrowaves[index] = true
    playPop()
    changed.emit()
    return true
}

func addToInventory(food: Food) {
    playerInventory[food] = playerInventory.get(food, 0) + 1
    changed.emit()
}

func removeFromInventory(food: Food) {
    playerInventory[food] = playerInventory.get(food, 0) - 1
    if (playerInventory.get(food, 0) <= 0) {
        playerInventory.erase(food)
    }

    changed.emit()
}

//How many are actually sitting in the bar, so not the ones in the air or being dragged
func leftInBar(food: Food) -> int {
    return playerInventory.get(food, 0) - flying.get(food, 0) - (1 if food == heldFood else 0)
}

func shownCount(food: Food) -> int {
    return maxi(leftInBar(food), 1)
}

func shownMoney() -> int {
    return maxi(playerMoney - flyingMoney, 0)
}

func earnMoney(amount: int, from: Vector2) {
    playerMoney += amount
    flyingMoney += amount
    changed.emit()

    var counter: HtmlView = get_tree().root.find_child("money-counter", true, false)
    var ghost := Ghost.new()
    ghost.money = amount
    ghost.notify_changed("money")
    counter.get_parent().add_child(ghost)
    ghost.fly(from, counter.query_selector(".money"))
    await ghost.tree_exited

    //It's landed, so let the counter go up
    flyingMoney = maxi(flyingMoney - amount, 0)
    changed.emit()

    //They might have left the game while it was flying
    if (counter.is_inside_tree()) {
        counter.query_selector(".money").play_effect("bounce")
    }
}

func flyToInventory(food: Food, from: Vector2) {
    flying[food] = flying.get(food, 0) + 1

    //Make sure the item is actually in the bar before aiming at it
    showInInventory(food)
    var bar: HtmlView = get_tree().root.find_child("inventory-bar", true, false)
    bar.update_now()
    var item := inventoryItem(bar, food)

    await launchGhost(food, from, item.query_selector(".inventory-icon")).tree_exited

    //It's landed, so let the counter go up
    flying[food] = maxi(flying.get(food, 0) - 1, 0)
    changed.emit()

    //They might have left the game while it was flying
    if (!bar.is_inside_tree()) {
        return
    }

    //Or already used it
    item = inventoryItem(bar, food)
    if (item) {
        item.query_selector(".inventory-icon").play_effect("bounce")
    }
}

func launchGhost(food: Food, from: Vector2, target: Object) -> Ghost {
    var ghost := Ghost.new()
    ghost.food = food
    ghost.notify_changed("food")

    //Goes in the game scene, so the menus cover it
    get_tree().root.find_child("inventory-bar", true, false).get_parent().add_child(ghost)
    ghost.fly(from, target)
    return ghost
}

/*Inventory bar*/
func inventorySide(side: String) -> Array[Food] {
    var foods: Array[Food] = playerInventory.keys()
    return foods.filter(func(food: Food) -> bool { return meals.has(food) == (side == "meals") })
}

func inventoryOnPage(side: String) -> Array[Food] {
    var first := inventoryPage(side) * inventoryPerPage
    return inventorySide(side).slice(first, first + inventoryPerPage)
}

func inventoryPageCount(side: String) -> int {
    return maxi(ceili(inventorySide(side).size() / float(inventoryPerPage)), 1)
}

//They might have used up everything on the last page
func inventoryPage(side: String) -> int {
    return mini(inventoryPages[side], inventoryPageCount(side) - 1)
}

func turnInventoryPage(side: String, by: int) {

    //Goes back around to the other end
    inventoryPages[side] = wrapi(inventoryPage(side) + by, 0, inventoryPageCount(side))
    playPop()
    changed.emit()
}

func showInInventory(food: Food) {
    var side := "meals" if meals.has(food) else "ingredients"
    inventoryPages[side] = inventorySide(side).find(food) / inventoryPerPage
    changed.emit()
}

func inventoryItem(bar: HtmlView, food: Food) -> HtmlElement {
    return bar.query_selector('[data-food="%s"]' % food.resource_path)
}

func orderableMeals() -> Array[Food] {
    return meals.filter(
        func(meal: Food) -> bool {
            return unlockedMeals.has(meal) && meal.requiredIngredients.all(
                func(food: Food) -> bool {
                    return unlockedIngredients.has(food)
                })
        })
}

func dragFood(food: Food, event: HtmlEvent) {
    event.data_transfer.set_data("meal" if meals.has(food) else "food", food)
    event.data_transfer.set_drag_image(event.target.query_selector(".inventory-icon"), Vector2(17, 17))

    //The tiniest bit of weight, without it the picture gets stuck on the edge of the bar
    event.data_transfer.weight = 0.01

    //The food is the cursor now
    Input.mouse_mode = Input.MOUSE_MODE_HIDDEN

    //Wait for the drag picture to be taken first, or there'd be nothing in it
    holdFood.call_deferred(food)
}

func holdFood(food: Food) {
    heldFood = food
    changed.emit()
}

func endDrag(food: Food) {
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

    //Nobody took it? Back to the inventory it goes
    if (heldFood) {
        heldFood = null
        flyToInventory(food, get_global_mouse_position())
        changed.emit()
    }
}

//What's under the mouse while dragging something out of a slot
func dragPicture(food: Food) -> Control {
    var ghost := Ghost.new()
    ghost.food = food
    ghost.isHeld = true
    ghost.notify_changed("food")
    ghost.notify_changed("isHeld")
    ghost.position = -ghost.size / 2

    //The mouse holds the corner of it, so this keeps the food in the middle
    var picture := Control.new()
    picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
    picture.add_child(ghost)
    return picture
}

func draggedFood(data: HtmlDataTransfer) -> Food {
    return data.get_data("food" if data.has_data("food") else "meal")
}

//Which slot it was in (or null if it came from the inventory)
func draggedFrom(data: HtmlDataTransfer) -> Node2D {
    return data.get_data("slot") if data.has_data("slot") else null
}

func takeDragged(data: HtmlDataTransfer) {
    if (draggedFrom(data)) {
        draggedFrom(data).setFood(null)
    } else {
        heldFood = null
        removeFromInventory(draggedFood(data))
    }
}

//Only food from a slot can be dropped on the inventory, the rest is already in it
func dragOverInventory(event: HtmlEvent) {
    if (event.data_transfer.has_data("slot")) {
        event.prevent_default()
    }
}

func dropOnInventory(event: HtmlEvent) {
    var food := draggedFood(event.data_transfer)
    takeDragged(event.data_transfer)
    addToInventory(food)
    flyToInventory(food, get_global_mouse_position())
}

func findRecipe(foods: Array[Food]) -> Food {
    if (foods.is_empty()) {
        return null
    }

    var recipes := meals + ingredients.filter(func(food: Food) -> bool { return food.advancedIngredient })
    for recipe: Food in recipes {
        var needed := recipe.requiredIngredients
        if (needed.size() == foods.size() && needed.all(
            func(food: Food) -> bool { return needed.count(food) == foods.count(food) })) {
                return recipe
            }
    }
    return null
}

//What the basic ingredients in it cost (so nobody can make money by cooking for the pig)
func materialCost(food: Food) -> int {
    if (!food.advancedIngredient && !meals.has(food)) {
        return food.cost
    }

    var total := 0
    for part in food.requiredIngredients {
        total += materialCost(part)
    }
    return total
}

func unlock(food: Food) {
    var unlocked := unlockedIngredients if ingredients.has(food) else unlockedMeals
    if (!unlocked.has(food)) {
        unlocked.append(food)
        changed.emit()
    }
}

/*Cookbook*/
func mealsOnPage() -> Array[Food] {
    var first := mealPage * mealsPerPage
    return meals.slice(first, first + mealsPerPage)
}

func mealPages() -> int {
    return ceili(meals.size() / float(mealsPerPage))
}

func turnPage(by: int) {

    //Goes back around to the other end
    mealPage = wrapi(mealPage + by, 0, mealPages())
    playPop()
    changed.emit()
}

/*Pausing*/
func _input(event: InputEvent) -> void {

    //Ignore the other mouse buttons, they block every click if the browser misses the release
    if (event is InputEventMouseButton && event.button_index != MOUSE_BUTTON_LEFT && !isWheel(event)) {
        get_viewport().set_input_as_handled()

        //Vivaldi never sends it for back and forward, so let go of them ourselves
        if (event.pressed) {
            var release := event.duplicate()
            release.pressed = false
            Input.parse_input_event(release)
        }
        return
    }

    if (!event.is_action_pressed("ui_cancel")) {
        return
    }

    //Only pause while actually playing (escape also cancels a drag, so leave those alone)
    if (!isPlaying() || get_viewport().gui_is_dragging()) {
        return
    }

    get_viewport().set_input_as_handled()
    if (optionsMenu) {
        closeOptions()
    } else if (pauseMenu) {
        resumeGame()
    } else {
        pauseGame()
    }
}

func isWheel(event: InputEventMouseButton) -> bool {
    return event.button_index >= MOUSE_BUTTON_WHEEL_UP && event.button_index <= MOUSE_BUTTON_WHEEL_RIGHT
}

func isPlaying() -> bool {
    var scene := get_tree().current_scene
    return scene && scenes.has("game") && scene.scene_file_path == scenes["game"].resource_path && !transition.is_running()
}

func pauseGame() {
    get_tree().paused = true
    pauseMenu = scenes["pause-menu"].instantiate()
    addMenu(pauseMenu)
}

//Menus cover the whole window, not just the café
func addMenu(menu: Control) {
    var layer := CanvasLayer.new()
    layer.add_child(menu)
    get_tree().current_scene.add_child(layer)
}

func resumeGame() {
    pauseMenu.get_parent().queue_free()
    pauseMenu = null
    get_tree().paused = false
}

func quitToMenu() {
    saveGame()
    pauseMenu = null
    LoadScene(scenes["main-menu"])
}

func openOptions() {
    optionsMenu = scenes["options"].instantiate()
    addMenu(optionsMenu)
}

func closeOptions() {

    //Not opened from the pause menu? Then go back to the main menu
    if (!optionsMenu) {
        LoadScene(scenes["main-menu"])
        return
    }

    optionsMenu.get_parent().queue_free()
    optionsMenu = null
}

/*Saving*/
func hasSave() -> bool {
    return FileAccess.file_exists("user://save.json")
}

func startGame() {
    sceneState = {}
    loadGameState(newGame)
    LoadScene(scenes["game"])
}

func continueGame() {
    var save := G.load_json("save")
    sceneState = save.get("scene", {})

    //Anyone with a save from before there was any training already knows what they're doing
    loadGameState(newGame.merged({"trained": true}, true).merged(save.get("game", {}), true))
    LoadScene(scenes["game"])
}

func autosave() {
    while (true) {
        await G.wait(2000)
        saveGame()
    }
}

func saveGame() {
    var nodes := get_tree().get_nodes_in_group("saved")
    var game := gameState()

    //Nothing has happened yet? Then don't go wiping the old save
    if (nodes.is_empty() || game == newGame) {
        return
    }

    var save := {"game": game, "scene": {}}
    for node in nodes {
        save["scene"][String(node.name)] = node.saveState()
    }

    if (save != lastSave) {
        lastSave = save
        G.save_json("save", save)
    }
}

func gameState() -> Dictionary {
    var inventory := {}
    for food in playerInventory {
        inventory[food.resource_path] = playerInventory[food]
    }
    return {
        "money": playerMoney,
        "inventory": inventory,
        "microwaves": Array(purchasedMicrowaves, TYPE_NIL, "", null),
        "meals": foodPaths(unlockedMeals),
        "ingredients": foodPaths(unlockedIngredients),
        "trained": isTrained,
    }
}

func loadGameState(state: Dictionary) {
    playerMoney = state["money"]

    //Refill the inventory, skipping any food that no longer exists
    playerInventory.clear()
    for path in state["inventory"] {
        if (foodAt(path)) {
            playerInventory[foodAt(path)] = state["inventory"][path]
        }
    }

    isTrained = state["trained"]
    purchasedMicrowaves.assign(state["microwaves"])
    unlockedMeals.assign(state["meals"].map(foodAt).filter(func(food) { return food != null }))
    unlockedIngredients.assign(state["ingredients"].map(foodAt).filter(func(food) { return food != null }))

    //Unlock all of the basic ingredients even the ones that weren't even in the dang game when the save was made
    for food in ingredients {
        if (!food.advancedIngredient) {
            unlock(food)
        }
    }

    //Nothing should be flying around yet
    flying.clear()
    flyingMoney = 0
    heldFood = null
    inventoryPages = {"ingredients": 0, "meals": 0}
    changed.emit()
}

//Food gets saved as its file path (or "" if there isn't any)
func foodPath(food: Food) -> String {
    return food.resource_path if food else ""
}

func foodPaths(foods: Array) -> Array {
    return foods.map(foodPath)
}

func foodAt(path: String) -> Food {
    return load(path) if ResourceLoader.exists(path) else null
}

/*Utils*/
func openLink(url: String) {
    OS.shell_open(url)
}

//Lets them hear how loud the sounds are
func playPop() {
    play_audio_one_shot(preload("uid://dyigu76n04fpa"), "sfx")
}

func LoadScene(scene: PackedScene, fadeTime: float=800) {
    if (transition && transition.is_running()) {
        return
    }

    var options := {"duration": fadeTime, "unpause": true}

    //First load? There's nothing to wipe away yet, so just match the menu's background
    if (!transition) {
        options["color"] = Color("#8c78a5")
    }

    //Otherwise wipe floor tiles across it, swap the scene, then wipe them away again
    else {
        options["shader"] = preload("res://shaders/tile_wipe.gdshader")
        options["easing"] = "linear"
    }

    transition = ForkFeatures.transition_to_scene(scene, options)
    await transition.finished
}
