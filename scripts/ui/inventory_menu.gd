extends PanelContainer

const Bindings := preload("res://scripts/player/control_bindings.gd")
const Catalog := preload("res://scripts/items/item_catalog.gd")
const ItemSlot := preload("res://scripts/ui/item_slot.gd")
const MIN_BAG_SLOTS: int = 50

signal hotbar_slot_pressed(index: int)
signal item_dropped(item_id: String, source_slot: int, destination_slot: int)
signal craft_requested(item_id: String)
signal consume_requested(item_id: String)
signal drop_coins(units: int)
signal close_requested

var shipyard := preload("res://scripts/ui/shipyard_panel.gd").new()
var wallet := preload("res://scripts/ui/gold_counter.gd").new()
var _distiller_slot: ItemSlot
var _hotkeys := PackedStringArray()
var _selected_item: String = ""
var _selected_slot: ItemSlot
var _bag_slots: Array[ItemSlot] = []
var _hotbar_slots: Array[ItemSlot] = []
var _recipe_buttons: Dictionary[String, Button] = {}
var _recipe_ingredients: Dictionary[String, Dictionary] = {}

@onready var _tabs: TabContainer = $Margin/VBox/Tabs
@onready var _bag: VBoxContainer = $Margin/VBox/Tabs/Bag
@onready var _inventory_grid: GridContainer = $Margin/VBox/Tabs/Bag/Slots
@onready var _craft_grid: GridContainer = $Margin/VBox/Tabs/Craft/RecipeScroll/Recipes
@onready var _craft_feedback: Label = $Margin/VBox/Tabs/Craft/Feedback
@onready var _close_button: Button = $Margin/VBox/CloseInvBtn


func _ready() -> void:
	_tabs.get_tab_bar().add_child(wallet)
	wallet.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	wallet.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	wallet.offset_right = -10
	_tabs.set_tab_title(0, "Inventário")
	_tabs.set_tab_title(1, "Criação")
	shipyard.name = "Estaleiro"
	_tabs.add_child(shipyard)
	_tabs.tab_changed.connect(_on_tab_changed)
	_bag.set_drag_forwarding(Callable(), _can_drop_to_bag, _drop_to_bag)
	_close_button.pressed.connect(func(): close_requested.emit())
	visibility_changed.connect(_on_visibility_changed)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = SIZE_EXPAND_FILL
	scroll.custom_minimum_size.y = 313
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_bag.add_child(scroll)
	_bag.move_child(scroll,0)
	_inventory_grid.reparent(scroll)
	_inventory_grid.size_flags_horizontal = SIZE_EXPAND_FILL
	scroll.set_drag_forwarding(Callable(),_can_drop_to_bag,_drop_to_bag)
	_build_bag()
	_build_recipes()


func setup_hotbar(container: HBoxContainer, slot_count: int) -> void:
	for index in range(slot_count):
		var slot := _new_slot(container, Vector2(75, 63))
		slot.name = "HotbarSlot%d" % (index + 1)
		slot.hotbar_index = index
		slot.pressed.connect(func(): hotbar_slot_pressed.emit(index))
		slot.secondary_pressed.connect(_secondary.bind(slot))
		slot.item_dropped.connect(_forward_drop)
		_hotbar_slots.append(slot)
	_on_visibility_changed()


func update_shortcuts(settings: Bindings) -> void:
	_close_button.text = "  Fechar [%s / Esc]  " % settings.label("toggle_inventory")
	_hotkeys.clear()
	for i in _hotbar_slots.size():
		var key := settings.label("hotbar_%d" % (i + 1))
		_hotkeys.append(key.replace("Clique Esq.", "ME").replace("Clique Dir.", "MD").left(7))


func selected_item() -> String:
	return _selected_item if visible and _tabs.current_tab == 0 else ""


func clear_selection() -> void:
	_select_item("")


func show_crafted_feedback() -> void:
	_craft_feedback.text = "Item criado."


func refresh(inventory: Dictionary, hotbar: Array[String], active_index: int, installed: Array[String], knows_distiller := false, wear = null) -> void:
	if _selected_item in hotbar or int(inventory.get(_selected_item, 0)) <= 0:
		_selected_item = ""

	var bag_index := 0
	for item_id: String in Catalog.ITEMS:
		var count: int = int(inventory.get(item_id, 0))
		if item_id in hotbar:
			count -= mini(count,Catalog.COIN_STACK) if item_id == "gold" else count
		while count > 0:
			if bag_index >= _bag_slots.size():
				_build_bag(bag_index+1)
			var slot := _bag_slots[bag_index]
			var units := mini(count,Catalog.COIN_STACK) if item_id == "gold" else count
			slot.set_item(item_id, str(units))
			slot.show_durability(wear)
			slot.set_highlighted(item_id == _selected_item and (item_id != "gold" or slot == _selected_slot))
			if Catalog.FRUITS.has(item_id) or Catalog.SEAFOOD.has(item_id):
				slot.tooltip_text += "\nClique direito para comer."
			bag_index += 1
			count -= units

	for index in range(bag_index, _bag_slots.size()):
		_bag_slots[index].set_item("")
		_bag_slots[index].set_highlighted(false)

	for index in range(_hotbar_slots.size()):
		var item_id: String = hotbar[index]
		var count: int = int(inventory.get(item_id, 0))
		if item_id == "gold":
			count = mini(count,Catalog.COIN_STACK)
		_hotbar_slots[index].set_item(item_id, str(count) if count > 0 else "", _hotkeys[index])
		_hotbar_slots[index].show_durability(wear)
		_hotbar_slots[index].set_highlighted(index == active_index)

	shipyard.refresh()
	for item_id: String in Catalog.RECIPES:
		var button: Button = _recipe_buttons[item_id]
		button.disabled = not Catalog.can_craft(item_id, inventory, installed, knows_distiller)
		button.text = "No convés" if item_id in installed else "Criar"
		if item_id == "deck_tile" and shipyard.player and not shipyard.player.can_make_module():
			button.disabled = true
			button.text = "Limite"
			button.tooltip_text = "Continue pela aba Estaleiro ou instale os módulos que já possui."
		elif item_id == "deck_tile":
			button.tooltip_text = ""
		if item_id == "distiller" and not knows_distiller:
			button.text = "Projeto no naufrágio"
		var ingredients: Dictionary = Catalog.RECIPES[item_id]
		for ingredient: String in ingredients:
			var count: int = int(inventory.get(ingredient, 0))
			var cost: int = ingredients[ingredient]
			var slot: ItemSlot = _recipe_ingredients[item_id][ingredient]
			slot.set_item(ingredient, "%d/%d" % [count, cost], "", count >= cost)


func update_condition(id: String, count: int, wear) -> void:
	# A successful swing changes one bar, not every recipe and slot.
	for slot in _hotbar_slots:
		if slot.item_id == id:
			slot.set_item(id, str(count), _hotkeys[slot.hotbar_index])
			slot.show_durability(wear)
			break


func _secondary(id: String, slot: ItemSlot) -> void:
	if id == "gold":
		drop_coins.emit(slot.units)
	else:
		consume_requested.emit(id)


func _build_bag(required := 0) -> void:
	for index in range(_bag_slots.size(),maxi(required,maxi(MIN_BAG_SLOTS, Catalog.ITEMS.size()))):
		var slot := _new_slot(_inventory_grid, Vector2(59, 57))
		slot.name = "BagSlot%d" % (index + 1)
		slot.draggable = true
		slot.drop_target = true
		slot.pressed.connect(func(): _select_item(slot.item_id, slot))
		slot.item_dropped.connect(_forward_drop)
		slot.secondary_pressed.connect(_secondary.bind(slot))
		_bag_slots.append(slot)


func _build_recipes() -> void:
	for item_id: String in Catalog.RECIPES:
		var card := PanelContainer.new()
		card.name = item_id
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var frame := StyleBoxFlat.new()
		frame.bg_color = Color(0.055, 0.105, 0.15)
		frame.border_color = Color(0.20, 0.32, 0.40)
		frame.set_border_width_all(1)
		frame.set_corner_radius_all(10)
		frame.set_content_margin_all(8)
		card.add_theme_stylebox_override("panel", frame)
		_craft_grid.add_child(card)

		var content := VBoxContainer.new()
		content.add_theme_constant_override("separation", 7)
		card.add_child(content)
		var materials := HBoxContainer.new()
		materials.alignment = BoxContainer.ALIGNMENT_CENTER
		materials.add_theme_constant_override("separation", 5)
		content.add_child(materials)

		var ingredients := {}
		for ingredient: String in Catalog.RECIPES[item_id]:
			ingredients[ingredient] = _new_slot(materials, Vector2(42, 54))
		_recipe_ingredients[item_id] = ingredients

		var arrow := Label.new()
		arrow.text = "→"
		arrow.modulate = Color(0.64, 0.79, 0.84)
		materials.add_child(arrow)
		var product := _new_slot(materials, Vector2(52, 54))
		if item_id == "distiller":
			_distiller_slot = product
		product.set_item(item_id)
		product.show_durability()
		product.set_highlighted(true)

		var craft_button := Button.new()
		craft_button.text = "Criar"
		craft_button.accessibility_name = "Criar %s" % Catalog.ITEMS[item_id]["name"]
		craft_button.custom_minimum_size.y = 29
		craft_button.disabled = true
		craft_button.pressed.connect(func(): craft_requested.emit(item_id))
		content.add_child(craft_button)
		_recipe_buttons[item_id] = craft_button


func set_wreck_hint(wreck: Vector2) -> void:
	var bearing := posmod(roundi(rad_to_deg(Vector2.UP.angle_to(wreck))), 360)
	_distiller_slot.tooltip_text += "\nDo ponto de partida, siga na direção do barril. O casco está a cerca de %d m, rumo %03d°." % [roundi(wreck.length()), bearing]


func _new_slot(container: Container, dimensions: Vector2) -> ItemSlot:
	var slot := ItemSlot.new()
	slot.custom_minimum_size = dimensions
	slot.focus_mode = Control.FOCUS_NONE
	container.add_child(slot)
	return slot


func _select_item(item_id: String, selected: ItemSlot = null) -> void:
	_selected_slot = selected
	_selected_item = item_id
	for slot in _bag_slots:
		slot.set_highlighted(not item_id.is_empty() and slot.item_id == item_id and (not selected or slot == selected))


func _on_visibility_changed() -> void:
	if not visible:
		clear_selection()
		_craft_feedback.text = ""
	for slot in _hotbar_slots:
		slot.draggable = visible
		slot.drop_target = visible
		slot.mouse_filter = Control.MOUSE_FILTER_STOP if visible else Control.MOUSE_FILTER_IGNORE


func _on_tab_changed(_index: int) -> void:
	clear_selection()
	_craft_feedback.text = ""


func _can_drop_to_bag(_position: Vector2, data: Variant) -> bool:
	return ItemSlot.is_item_drag(data) and data.source_slot >= 0


func _drop_to_bag(_position: Vector2, data: Variant) -> void:
	_forward_drop(data.item_id, data.source_slot, -1)


func _forward_drop(item_id: String, source_slot: int, destination_slot: int) -> void:
	item_dropped.emit(item_id, source_slot, destination_slot)
