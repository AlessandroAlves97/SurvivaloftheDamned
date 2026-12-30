extends PanelContainer

const Catalog := preload("res://scripts/items/item_catalog.gd")
const ItemSlot := preload("res://scripts/ui/item_slot.gd")

signal transfer_requested(item_id: String, deposit: bool, whole_stack: bool)
signal close_requested

var _bag_selection: String = ""
var _chest_selection: String = ""
var _bag_slots: Array[ItemSlot] = []
var _chest_slots: Array[ItemSlot] = []
var _partial := false
var _loot_only := false
var _selected_slots: Array[ItemSlot] = [null, null]
var _moving_units := 0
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
	_selected_slots.fill(null)
	_storage_session += 1
	for slot in _bag_slots + _chest_slots:
		slot.storage_session = _storage_session
	show()


func show_transfer_hint(message: String) -> void:
	_transfer_hint.text = message


func refresh(inventory: Dictionary, stored: Dictionary, used: int, limit: int, bag_wear = null, chest_wear = null, loot_only := false) -> void:
	_transfer_hint.text = _default_hint
	_capacity.text = "Baú   %d / %d itens" % [used, limit]
	_loot_only = loot_only
	_has_space = used < limit
	_partial = int(stored.get("gold",0)) % Catalog.COIN_STACK != 0
	if loot_only:
		_capacity.text = "Saque   ·   %d itens" % used
		_transfer_hint.text = "Retire o saque com dois cliques ou arraste para o inventário."
	if int(inventory.get(_bag_selection, 0)) == 0:
		_bag_selection = ""
	if int(stored.get(_chest_selection, 0)) == 0:
		_chest_selection = ""
	_fill_slots(_bag_slots, inventory, _bag_selection, bag_wear)
	_fill_slots(_chest_slots, stored, _chest_selection, chest_wear)
	if _bag_selection == "gold" and _selected_slots[1].item_id != "gold":
		_bag_selection = ""
	if _chest_selection == "gold" and _selected_slots[0].item_id != "gold":
		_chest_selection = ""
	_update_actions()


func _build_slots(grid: GridContainer, slots: Array[ItemSlot], in_bag: bool) -> void:
	var rows := ceili(float(maxi(slots.size()+1,Catalog.ITEMS.size()))/grid.columns)
	for index in range(slots.size(),rows * grid.columns):
		var slot := ItemSlot.new()
		slot.custom_minimum_size = Vector2(56, 55)
		slot.focus_mode = Control.FOCUS_NONE
		slot.draggable = true
		slot.storage_side = ItemSlot.StorageSide.INVENTORY if in_bag else ItemSlot.StorageSide.CONTAINER
		slot.storage_session = _storage_session
		grid.add_child(slot)
		slot.pressed.connect(func(): _select(slot, in_bag))
		slot.storage_double_clicked.connect(func(item_id: String): _move_stack(item_id,in_bag,slot.units))
		_set_storage_drop_target(slot, in_bag)
		slots.append(slot)


func _set_storage_drop_target(target: Control, in_bag: bool) -> void:
	target.set_drag_forwarding(Callable(), _can_drop_stack.bind(in_bag), _drop_stack.bind(in_bag))


func _can_drop_stack(_position: Vector2, data: Variant, in_bag: bool) -> bool:
	if not visible or not data is Dictionary or (not in_bag and not _accepts(data.get("item_id",""))):
		return false
	var origin := ItemSlot.StorageSide.CONTAINER if in_bag else ItemSlot.StorageSide.INVENTORY
	return data.get("storage_session") == _storage_session and data.get("storage_side") == origin and Catalog.ITEMS.has(data.get("item_id"))


func _drop_stack(position: Vector2, data: Variant, in_bag: bool) -> void:
	if _can_drop_stack(position, data, in_bag):
		_move_stack(data.item_id,not in_bag,data.get("units",Catalog.COIN_STACK))


func _fill_slots(slots: Array[ItemSlot], quantities: Dictionary, selection: String, wear) -> void:
	var index: int = 0
	for item_id: String in Catalog.ITEMS:
		var quantity: int = int(quantities.get(item_id, 0))
		var bag := is_same(slots,_bag_slots)
		while quantity > 0:
			if index >= slots.size():
				_build_slots(_bag_grid if bag else _chest_grid,slots,bag)
			var units := mini(quantity,Catalog.COIN_STACK) if item_id == "gold" else quantity
			slots[index].set_item(item_id,str(units))
			slots[index].show_durability(wear)
			slots[index].set_highlighted(item_id == selection and (item_id != "gold" or _selected_slots[int(bag)] == slots[index]))
			quantity -= units
			index += 1
	for empty_index in range(index, slots.size()):
		slots[empty_index].set_item("")
		slots[empty_index].set_highlighted(false)


func _accepts(id: String) -> bool:
	return not _loot_only and (_has_space or (id == "gold" and _partial))


func stack_size(deposit: bool) -> int:
	if _moving_units > 0:
		return _moving_units
	var slot := _selected_slots[int(deposit)]
	return slot.units if slot and slot.item_id == "gold" else Catalog.COIN_STACK


func _move_stack(id: String, deposit: bool, units: int) -> void:
	_moving_units = units
	transfer_requested.emit(id,deposit,true)
	_moving_units = 0


func _select(selected: ItemSlot, in_bag: bool) -> void:
	var item_id := selected.item_id
	_selected_slots[int(in_bag)] = selected
	var slots: Array[ItemSlot] = _bag_slots if in_bag else _chest_slots
	if in_bag:
		_bag_selection = item_id
	else:
		_chest_selection = item_id
	for slot in slots:
		slot.set_highlighted(not item_id.is_empty() and slot == selected)
	_update_actions()


func _update_actions() -> void:
	_deposit_one.disabled = _bag_selection.is_empty() or not _accepts(_bag_selection)
	_deposit_stack.disabled = _deposit_one.disabled
	_withdraw_one.disabled = _chest_selection.is_empty()
	_withdraw_stack.disabled = _withdraw_one.disabled
