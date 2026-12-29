extends PanelContainer

const Catalog := preload("res://scripts/items/item_catalog.gd")
const ItemSlot := preload("res://scripts/ui/item_slot.gd")

signal transfer_requested(item_id: String, deposit: bool, whole_stack: bool)
signal close_requested

var _bag_selection: String = ""
var _chest_selection: String = ""
var _bag_slots: Array[ItemSlot] = []
var _chest_slots: Array[ItemSlot] = []
var _has_space: bool = false
var _storage_session: int = 0

@onready var _transfer_hint: Label = $Margin/VBox/TransferHint
@onready var _default_hint := _transfer_hint.text
@onready var _title: Label = $Margin/VBox/Title
@onready var _capacity: Label = $Margin/VBox/Columns/Storage/Capacity
@onready var _bag_grid: GridContainer = $Margin/VBox/Columns/Bag/Scroll/Slots
@onready var _chest_grid: GridContainer = $Margin/VBox/Columns/Storage/Scroll/Slots
@onready var _deposit_one: Button = $Margin/VBox/Columns/Bag/Actions/DepositOne
@onready var _deposit_stack: Button = $Margin/VBox/Columns/Bag/Actions/DepositStack
@onready var _withdraw_one: Button = $Margin/VBox/Columns/Storage/Actions/WithdrawOne
@onready var _withdraw_stack: Button = $Margin/VBox/Columns/Storage/Actions/WithdrawStack


func _ready() -> void:
	_build_slots(_bag_grid, _bag_slots, true)
	_build_slots(_chest_grid, _chest_slots, false)
	_set_storage_drop_target(_bag_grid, true)
	_set_storage_drop_target(_chest_grid, false)
	_set_storage_drop_target(_bag_grid.get_parent(), true)
	_set_storage_drop_target(_chest_grid.get_parent(), false)
	_deposit_one.pressed.connect(func(): transfer_requested.emit(_bag_selection, true, false))
	_deposit_stack.pressed.connect(func(): transfer_requested.emit(_bag_selection, true, true))
	_withdraw_one.pressed.connect(func(): transfer_requested.emit(_chest_selection, false, false))
	_withdraw_stack.pressed.connect(func(): transfer_requested.emit(_chest_selection, false, true))
	$Margin/VBox/Close.pressed.connect(func(): close_requested.emit())


func open(title: String) -> void:
	_bag_grid.get_parent().scroll_vertical = 0
	_chest_grid.get_parent().scroll_vertical = 0
	_title.text = title
	_bag_selection = ""
	_chest_selection = ""
	_storage_session += 1
	for slot in _bag_slots + _chest_slots:
		slot.storage_session = _storage_session
	show()


func show_transfer_hint(message: String) -> void:
	_transfer_hint.text = message


func refresh(inventory: Dictionary, stored: Dictionary, used: int, limit: int, bag_wear = null, chest_wear = null) -> void:
	_transfer_hint.text = _default_hint
	_capacity.text = "Baú   %d / %d itens" % [used, limit]
	_has_space = used < limit
	if int(inventory.get(_bag_selection, 0)) == 0:
		_bag_selection = ""
	if int(stored.get(_chest_selection, 0)) == 0:
		_chest_selection = ""
	_fill_slots(_bag_slots, inventory, _bag_selection, bag_wear)
	_fill_slots(_chest_slots, stored, _chest_selection, chest_wear)
	_update_actions()


func _build_slots(grid: GridContainer, slots: Array[ItemSlot], in_bag: bool) -> void:
	var rows: int = maxi(2, ceili(float(Catalog.ITEMS.size()) / grid.columns))
	for index in range(rows * grid.columns):
		var slot := ItemSlot.new()
		slot.custom_minimum_size = Vector2(56, 55)
		slot.focus_mode = Control.FOCUS_NONE
		slot.draggable = true
		slot.storage_side = ItemSlot.StorageSide.INVENTORY if in_bag else ItemSlot.StorageSide.CONTAINER
		grid.add_child(slot)
		slot.pressed.connect(func(): _select(slot.item_id, in_bag))
		slot.storage_double_clicked.connect(func(item_id: String): transfer_requested.emit(item_id, in_bag, true))
		_set_storage_drop_target(slot, in_bag)
		slots.append(slot)


func _set_storage_drop_target(target: Control, in_bag: bool) -> void:
	target.set_drag_forwarding(Callable(), _can_drop_stack.bind(in_bag), _drop_stack.bind(in_bag))


func _can_drop_stack(_position: Vector2, data: Variant, in_bag: bool) -> bool:
	if not visible or (not in_bag and not _has_space) or not data is Dictionary:
		return false
	var origin := ItemSlot.StorageSide.CONTAINER if in_bag else ItemSlot.StorageSide.INVENTORY
	return data.get("storage_session") == _storage_session and data.get("storage_side") == origin and Catalog.ITEMS.has(data.get("item_id"))


func _drop_stack(position: Vector2, data: Variant, in_bag: bool) -> void:
	if _can_drop_stack(position, data, in_bag):
		transfer_requested.emit(data.item_id, not in_bag, true)


func _fill_slots(slots: Array[ItemSlot], quantities: Dictionary, selection: String, wear) -> void:
	var index: int = 0
	for item_id: String in Catalog.ITEMS:
		var quantity: int = int(quantities.get(item_id, 0))
		if quantity <= 0:
			continue
		slots[index].set_item(item_id, str(quantity))
		slots[index].show_durability(wear)
		slots[index].set_highlighted(item_id == selection)
		index += 1
	for empty_index in range(index, slots.size()):
		slots[empty_index].set_item("")
		slots[empty_index].set_highlighted(false)


func _select(item_id: String, in_bag: bool) -> void:
	var slots: Array[ItemSlot] = _bag_slots if in_bag else _chest_slots
	if in_bag:
		_bag_selection = item_id
	else:
		_chest_selection = item_id
	for slot in slots:
		slot.set_highlighted(not item_id.is_empty() and slot.item_id == item_id)
	_update_actions()


func _update_actions() -> void:
	_deposit_one.disabled = _bag_selection.is_empty() or not _has_space
	_deposit_stack.disabled = _deposit_one.disabled
	_withdraw_one.disabled = _chest_selection.is_empty()
	_withdraw_stack.disabled = _withdraw_one.disabled
