extends SceneTree

const Catalog := preload("res://scripts/items/item_catalog.gd")

var failures := 0
var checks := 0
var pointer := Vector2.ZERO


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, description: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL: ", description)


func _key(key: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.keycode = key
	event.pressed = true
	root.push_input(event, true)
	var release := event.duplicate() as InputEventKey
	release.pressed = false
	root.push_input(release, true)


func _move(point: Vector2, mask: MouseButtonMask = 0) -> void:
	var event := InputEventMouseMotion.new()
	event.position = point
	event.global_position = point
	event.relative = point - pointer
	event.button_mask = mask
	pointer = point
	root.push_input(event, true)


func _mouse(pressed: bool, button: MouseButton = MOUSE_BUTTON_LEFT) -> void:
	var event := InputEventMouseButton.new()
	event.position = pointer
	event.global_position = pointer
	event.pressed = pressed
	event.button_index = button
	if pressed:
		event.button_mask = MOUSE_BUTTON_MASK_LEFT if button == MOUSE_BUTTON_LEFT else MOUSE_BUTTON_MASK_RIGHT
	root.push_input(event, true)


func _click(control: Control, button: MouseButton = MOUSE_BUTTON_LEFT) -> void:
	_move(control.get_global_rect().get_center())
	_mouse(true, button)
	_mouse(false, button)


func _drag(source: Control, point: Vector2) -> void:
	_move(source.get_global_rect().get_center())
	_mouse(true)
	_move(pointer + Vector2(11.0, 0.0), MOUSE_BUTTON_MASK_LEFT)
	_check(root.gui_is_dragging(), "Godot starts a drag from an item slot")
	_move(point, MOUSE_BUTTON_MASK_LEFT)
	_mouse(false)


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		root.size = Vector2i(1152, 648)
	if change_scene_to_file("res://scenes/world/main_world.tscn") != OK:
		printerr("FAIL: main scene failed to load")
		quit(1)
		return
	for frame in range(4):
		await process_frame

	var player = current_scene.player
	player.mouse_sensitivity = 0.0
	var menu = player.inventory_menu
	var bar: Control = player.hotbar_slots_container
	_key(KEY_TAB)
	await process_frame
	_check(menu.visible and menu._tabs.current_tab == 0, "Tab opens the inventory")
	_check(menu._bag_slots.size() == maxi(menu.MIN_BAG_SLOTS, Catalog.ITEMS.size()) and menu._hotbar_slots.size() == 6, "bag and hotbar have genuine slots")
	_check(menu._bag_slots[0].item_id == "" and menu._bag_slots[0].tooltip_text == "", "empty slots have no item information")
	player.add_wood(18)
	player.add_fish(3)
	await process_frame
	_check(player.hotbar[0] == "wood" and player.hotbar[1] == "fish", "new pickups fill the first available slots")
	_check(menu._bag_slots[0].item_id == "", "assigned stacks appear only on the bar")
	for close_key in [KEY_TAB, KEY_ESCAPE]:
		_move(Vector2(5, 5))
		_move(bar.get_child(0).get_global_rect().get_center())
		await create_timer(0.68).timeout
		var panel: PopupPanel
		for child in bar.get_child(0).get_children(true):
			if child is PopupPanel and child.visible:
				panel = child
		_check(is_instance_valid(panel), "hotbar shows details during hover")
		_key(close_key)
		await process_frame
		_check(not menu.visible and (not is_instance_valid(panel) or not panel.visible), "closing dismisses hotbar tooltip")
		_key(KEY_TAB)
		await process_frame
	_drag(bar.get_child(0), menu._bag_slots[0].get_global_rect().get_center())
	_drag(bar.get_child(1), menu._bag_slots[1].get_global_rect().get_center())
	var wood: Button = menu._bag_slots[0]
	_check(wood.text == "" and wood.tooltip_text.begins_with("Madeira\n") and menu._bag_slots[0]._icon.texture != null,
		"an owned item shows a texture and keeps the item name and details in the tooltip")
	_click(wood)
	_check(menu.selected_item() == "wood", "clicking a stack selects it")
	_key(KEY_3)
	_check(player.hotbar[2] == "wood" and player.selected_hotbar_slot == 2, "a number assigns an item to the requested slot")
	_drag(menu._bag_slots[0], bar.get_child(2).get_global_rect().get_center())
	_check(player.hotbar[2] == "fish" and player.inventory["wood"] == 18,
		"dropping into an occupied hotbar slot replaces its shortcut and keeps the old stack")
	_drag(bar.get_child(2), bar.get_child(1).get_global_rect().get_center())
	_check(player.hotbar[2] == "" and player.hotbar[1] == "fish", "dragging between hotbar slots moves the shortcut")
	_drag(bar.get_child(1), menu._bag_slots[6].get_global_rect().get_center())
	_check(player.hotbar[1] == "" and player.inventory["fish"] == 3, "dropping a hotbar item in the bag unassigns it")
	_click(wood)
	_click(bar.get_child(4))
	_check(player.hotbar[4] == "wood", "clicking the hotbar assigns the selected item")
	_click(menu._bag_slots[0])
	_key(KEY_5)
	_check(player.hotbar[4] == "fish" and player.inventory["wood"] == 18, "number key replaces an occupied shortcut")
	_key(KEY_TAB)
	_check(not menu.visible and player._get_equipped_item() == "fish", "closing inventory leaves the assigned item equipped")
	_key(KEY_TAB)
	await process_frame

	var tabs: TabBar = menu._tabs.get_tab_bar()
	_move(tabs.get_global_rect().position + tabs.get_tab_rect(1).get_center())
	_mouse(true)
	_mouse(false)
	await process_frame
	_check(menu._tabs.current_tab == 1 and not menu._bag.visible and menu._craft_grid.is_visible_in_tree(), "click switches to the separate craft tab")
	_check(menu._recipe_buttons.size() == Catalog.RECIPES.size() and menu._recipe_buttons.has("axe") and menu._recipe_buttons.has("pickaxe") and not menu._recipe_buttons.has("sail"), "existing recipes remain available and the mast uses repair")
	var wood_cost = menu._recipe_ingredients["fishing_rod"]["wood"]
	var fish_cost = menu._recipe_ingredients["fishing_rod"]["fish"]
	_check(wood_cost._count.text == "18/3" and fish_cost._count.text == "3/1", "craft displays owned and required quantities for both ingredients")
	_check(wood_cost._icon.texture != null and fish_cost._icon.texture != null, "recipe ingredients use item previews")
	_move(Vector2(10, 10))
	_click(menu._recipe_buttons["fishing_rod"])
	_check(player.inventory["wood"] == 15 and player.inventory["fish"] == 2 and player.inventory["fishing_rod"] == 1, "craft deducts both costs and adds the product")
	_check(menu._recipe_buttons["fishing_rod"].disabled and player.hotbar[0] == "fishing_rod" and player.selected_hotbar_slot == 4, "craft fills first open slot without changing selection")
	_check(not menu._recipe_buttons.has("empty_canteen") and not Catalog.ITEMS.has("water_bottle"), "sem receita de garrafa ou cantil")
	_click(menu._recipe_buttons["chest"])
	_click(menu._recipe_buttons["paddle"])
	_check(player.inventory["wood"] == 5 and player.inventory["empty_canteen"] == 0 and player.inventory["chest"] == 1 and player.inventory["paddle"] == 1, "all other recipe costs are preserved")
	_check(menu._recipe_buttons["chest"].disabled and menu._recipe_ingredients["chest"]["wood"]._count.text == "5/6", "craft updates unavailable recipes")

	_move(tabs.get_global_rect().position + tabs.get_tab_rect(0).get_center())
	_mouse(true)
	_mouse(false)
	await process_frame
	_check(menu._tabs.current_tab == 0 and menu._bag.is_visible_in_tree(), "can return to the inventory tab")
	_check(menu._bag_slots[0].item_id == "wood" and menu._bag_slots[1].item_id == "" and player.hotbar == ["fishing_rod", "chest", "paddle", "", "fish", ""], "crafted items appear once, on the bar")
	_move(Vector2(10, 10))
	_move(menu._bag_slots[0].get_global_rect().get_center())
	_check(root.gui_get_hovered_control() == menu._bag_slots[0], "cursor hovers the inventory item itself")
	player.hunger = 20.0
	_click(bar.get_child(4), MOUSE_BUTTON_RIGHT)
	_check(not menu.visible and player.inventory.fish == 2, "right-click closes the menu to show the animation")
	await create_timer(1.0).timeout
	_check(player.inventory["fish"] == 1 and player.hunger >= 49.0, "right-clicking a fish on the hotbar consumes it")
	_key(KEY_TAB)
	await process_frame
	_drag(bar.get_child(4), menu._bag_slots[6].get_global_rect().get_center())
	_click(menu._bag_slots[1], MOUSE_BUTTON_RIGHT)
	await create_timer(1.0).timeout
	_key(KEY_TAB)
	await process_frame
	_check(player.inventory["fish"] == 0 and player.hotbar[4] == "", "eating from the backpack consumes the remaining fish")
	_click(menu._bag_slots[0])
	_key(KEY_2)
	_drag(bar.get_child(1), Vector2(12, 90))
	_check(player.hotbar[1] == "wood", "dragging to an invalid area preserves the shortcut")
	player.receive_resources({"compass": 1, "wood": 18, "fiber": 3, "stone": 2}, "")
	var full = player.hotbar.duplicate()
	player._craft_item("deck_tile")
	_check(not full.has("") and player.hotbar == full and player.inventory.deck_tile == 1, "full hotbar keeps crafted stack in bag")
	player._remove_item("stone", 2)
	player._craft_item("deck_tile")
	player._craft_item("deck_tile")
	_check(player.hotbar.count("deck_tile") == 1 and player.inventory.deck_tile == 3, "more crafts merge into one shortcut")
	player._trigger_death("regressão")
	_key(KEY_SPACE)
	_check(not player.is_dead and player.inventory.values().all(func(count): return count == 0)
		and player.hotbar.all(func(id): return id.is_empty()), "respawn clears bag and hotbar together")

	print("Inventory regression: ", checks, " checks, ", failures, " failures.")
	quit(1 if failures > 0 else 0)
