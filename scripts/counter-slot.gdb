extends "res://scripts/microwave-item-slot.gdb"

signal mealPlaced

//Where the meal can be clicked
const DROP_AREA := Rect2(-12, -20, 24, 28)

//Whoever is coming for the meal
var customer: Node2D
@onready var dropZone: DropZone2D = $"drop-zone"

func _ready() -> void {
    dropZone.accept_check = canDrop
    dropZone.dropped.connect(drop)
    dropZone.drag_started.connect(updateSpot.unbind(1))
    dropZone.drag_ended.connect(updateSpot)
    super()
}

func isFree() -> bool {
    return !food && !customer
}

func setFood(newFood: Food) {
    super(newFood)
    updateSpot()
}

func setCustomer(newCustomer: Node2D) {
    customer = newCustomer
    updateSpot()
}

func updateSpot() {

    showSpot(dropZone.is_drag_possible())

    pointer_filter = Control.MOUSE_FILTER_STOP if food && !customer else Control.MOUSE_FILTER_IGNORE
}

//Not while somebody is coming for the meal that's on it
func canDrop(data: Variant) -> bool {
    return data is HtmlDataTransfer && data.has_data("meal") && !customer
}

func drop(data: Variant, _at: Vector2) {
    swapFood(data)
    mealPlaced.emit()
}

//Somebody might have ordered it while it was being dragged around
func foodReturned() {
    mealPlaced.emit()
}

func _pointer_has_point(point: Vector2) -> bool {
    return DROP_AREA.has_point(point)
}

func _get_drag_data(_at: Vector2) -> Variant {

    //Pick the meal up, as long as nobody is coming for it
    return null if customer else pickUp()
}
