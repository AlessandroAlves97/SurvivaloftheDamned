extends Control

const Merchant := preload("res://scripts/structures/village_merchant.gd")
const Market := preload("res://scripts/items/market.gd")
const Catalog := preload("res://scripts/items/item_catalog.gd")
const Purse := preload("res://scripts/ui/gold_counter.gd")
const GOLD := Color("f4ce88")
const PALE := Color("f4ead2")
const MUTED := Color("a7bfc3")
const DARK := Color("101e25")
const EDGE := Color("48565a")

signal close_requested
signal trade_requested(item: String, buying: bool, count: int)

class Offer extends "res://scripts/ui/item_slot.gd":
	func display(id: String, price: int, owned: int, buying: bool, wear) -> void:
		set_item(id,str(price),"" if buying or owned == 0 else "×%d" % owned)
		_icon.offset_bottom = -20
		_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_count.add_theme_font_size_override("font_size",14)
		_count.modulate = Color("ffda90")
		_key.add_theme_font_size_override("font_size",12)
		_icon.modulate.a = 1.0 if buying or owned > 0 else .32
		tooltip_text += "\n%d Ouro por unidade" % price
		accessibility_name += " · %d Ouro" % price
		if not buying and owned > 0 and Catalog.durability(id) > 0:
			tooltip_text += "\nDurabilidade · %d / %d" % [wear.current(id),Catalog.durability(id)]


var merchant: Node3D
var buying := true
var selected := ""
var count := 1
var _player
var _bank := PanelContainer.new()
var _balance: Label
var _amount := SpinBox.new()
var _notice: Label
var _deposit: Button
var _withdraw: Button
var _panel := PanelContainer.new()
var _wallet := Purse.new()
var _scroll := ScrollContainer.new()
var _grid := GridContainer.new()
var _title: Label
var _job: Label
var _speech: Label
var _name_label: Label
var _details: Label
var _hint: Label
var _number: Label
var _buy: Button
var _sell: Button
var _minus: Button
var _plus: Button
var _maximum: Button
var _confirm: Button


func _ready() -> void:
	hide()
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var frame := _style(Color("101d24fa"),Color("a5804d"),1)
	frame.set_content_margin_all(19)
	_panel.add_theme_stylebox_override("panel",frame)
	add_child(_panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation",9)
	_panel.add_child(column)
	var heading := _row(column)
	_title = _label(heading,32,PALE)
	_title.add_theme_font_override("font",preload("res://assets/ui/menu/EBGaramond.ttf"))
	_title.size_flags_horizontal = SIZE_EXPAND_FILL
	heading.add_child(_wallet)
	_job = _label(column,15,GOLD)
	_speech = _label(column,15,MUTED)
	_speech.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_speech.custom_minimum_size = Vector2(382,46)
	_speech.size.x = 382
	var tabs := _row(column)
	_buy = _button(tabs,"Comprar",func(): _tab(true))
	_sell = _button(tabs,"Vender",func(): _tab(false))
	_buy.size_flags_horizontal = SIZE_EXPAND_FILL
	_sell.size_flags_horizontal = SIZE_EXPAND_FILL
	column.add_child(_scroll)
	_scroll.follow_focus = true
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.custom_minimum_size.y = 157
	_scroll.size_flags_vertical = SIZE_EXPAND_FILL
	_grid.columns = 5
	_grid.add_theme_constant_override("h_separation",7)
	_grid.add_theme_constant_override("v_separation",7)
	_scroll.add_child(_grid)
	_name_label = _label(column,18,PALE)
	_details = _label(column,14,MUTED)
	var quantity := _row(column)
	_label(quantity,15,PALE).text = "Quantidade"
	_minus = _button(quantity,"−",func(): _change(count-1))
	_number = _label(quantity,17,GOLD)
	_number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_number.size_flags_horizontal = SIZE_EXPAND_FILL
	_plus = _button(quantity,"+",func(): _change(count+1))
	_maximum = _button(quantity,"Máx.",func(): _change(Market.MAX_BATCH))
	_hint = _label(column,14,GOLD)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var footer := _row(column)
	_button(footer,"Fechar [Esc]",func(): close_requested.emit())
	_confirm = _button(footer,"",func(): trade_requested.emit(selected,buying,count))
	_confirm.size_flags_horizontal = SIZE_EXPAND_FILL
	_accent(_confirm,true)
	_panel.minimum_size_changed.connect(_layout)
	resized.connect(_layout)
	_layout()
	_build_bank(frame)


func _build_bank(frame: StyleBoxFlat) -> void:
	add_child(_bank)
	_bank.add_theme_stylebox_override("panel",frame)
	_bank.hide()
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation",13)
	_bank.add_child(body)
	var header := _label(body,32,GOLD)
	header.add_theme_font_override("font",_title.get_theme_font("font"))
	header.text = "Banco da vila"
	_label(body,15,MUTED).text = "O Ouro depositado fica protegido ao morrer."
	_balance = _label(body,18,PALE)
	var qty := _row(body)
	_label(qty,15,PALE).text = "Moedas"
	_amount.min_value = 1
	_amount.max_value = Market.MAX_CASH
	_amount.size_flags_horizontal = SIZE_EXPAND_FILL
	_amount.update_on_text_changed = true
	qty.add_child(_amount)
	_amount.value_changed.connect(_bank_update)
	_button(qty,"Em mãos",func(): _amount.value = _player.inventory.gold)
	_button(qty,"No banco",func(): _amount.value = mini(_player.gold,Market.MAX_CASH-_player.inventory.gold))
	var actions := _row(body)
	_deposit = _button(actions,"Depositar",func(): trade_requested.emit("gold",true,int(_amount.value)))
	_withdraw = _button(actions,"Sacar",func(): trade_requested.emit("gold",false,int(_amount.value)))
	for b in [_deposit,_withdraw]:
		b.size_flags_horizontal = SIZE_EXPAND_FILL
	_accent(_deposit,true)
	_notice = _label(body,14,GOLD)
	_button(body,"Fechar [Esc]",func(): close_requested.emit())
	_bank.custom_minimum_size = Vector2(430,310)
	_bank.set_anchors_and_offsets_preset(PRESET_CENTER,PRESET_MODE_MINSIZE)
	_bank.grow_horizontal = GROW_DIRECTION_BOTH
	_bank.grow_vertical = GROW_DIRECTION_BOTH


func _bank_update(_value := 0.0) -> void:
	if not _player or not _bank.visible:
		return
	var cash: int = _player.inventory.gold
	_balance.text = "Em mãos   %d      ·      Banco   %d" % [cash,_player.gold]
	_deposit.disabled = _amount.value > mini(cash,Market.MAX_GOLD-_player.gold)
	_withdraw.disabled = _amount.value > mini(_player.gold,Market.MAX_CASH-cash)
	_notice.text = "Escolha uma quantia disponível." if _deposit.disabled and _withdraw.disabled else ""


func open_bank(player, bank: Node3D) -> void:
	_player = player
	merchant = bank
	_panel.hide()
	_bank.show()
	show()
	_amount.value = maxi(1,player.inventory.gold)
	_bank_update()


func bank_receipt(deposit: bool, units: int) -> void:
	_bank_update()
	_notice.text = ("Depósito de %d Ouro." if deposit else "Saque de %d Ouro.") % units


func _layout() -> void:
	_panel.size = Vector2(420,554)
	var ratio := minf(1.0,minf((size.y-22)/_panel.size.y,(size.x-16)/_panel.size.x))
	_panel.scale = Vector2.ONE*maxf(.1,ratio)
	_panel.position = Vector2(size.x-_panel.size.x*ratio-minf(30,size.x*.026),(size.y-_panel.size.y*ratio)*.5).round()


func open(player, seller: Merchant) -> void:
	_bank.hide()
	_panel.show()
	merchant = seller
	_player = player
	_title.text = seller.title
	_job.text = seller.occupation
	_speech.text = seller.greeting()
	show()
	_tab(true)
	_layout()


func dismiss() -> void:
	hide()
	merchant = null
	_player = null


func _tab(purchase: bool) -> void:
	buying = purchase
	_accent(_buy,buying)
	_accent(_sell,not buying)
	for old in _grid.get_children():
		_grid.remove_child(old)
		old.queue_free()
	var stock := Market.prices(merchant.smith,buying)
	# Put the player's goods first. The dim slots teach what else can be sold.
	var ids := stock.keys()
	if not buying:
		ids = ids.filter(_owned)+ids.filter(func(id): return not _owned(id))
	for id: String in ids:
		var slot := Offer.new()
		_grid.add_child(slot)
		slot.custom_minimum_size = Vector2(66,74)
		slot.add_theme_stylebox_override("focus",_style(Color.TRANSPARENT,Color("a1d3cb"),2))
		slot.pressed.connect(_select.bind(id))
		slot.item_id = id
	_refresh_offers()
	_scroll.scroll_vertical = 0
	_select(ids[0])


func _owned(id: String) -> bool:
	return _player.inventory.get(id,0) > 0


func _refresh_offers() -> void:
	_wallet.set_balance(Market.funds(_player))
	_wallet.tooltip_text = "Em mãos %d  ·  Banco %d" % [_player.inventory.gold,_player.gold]
	_wallet.mouse_filter = MOUSE_FILTER_PASS
	for slot: Offer in _grid.get_children():
		var id := slot.item_id
		var price := Market.total(_player,merchant.smith,buying,id,1)
		slot.display(id,price,_player.inventory[id],buying,_player.wear)


func _select(id: String) -> void:
	selected = id
	for slot: Offer in _grid.get_children():
		slot.set_highlighted(slot.item_id == id)
		if slot.item_id == id:
			slot.grab_focus()
	_change(1)


func _change(amount: int) -> void:
	var available := Market.limit(_player,merchant.smith,buying,selected)
	count = clampi(amount,1,maxi(1,available))
	_number.text = str(count)
	_minus.disabled = count <= 1
	_plus.disabled = count >= available
	_maximum.disabled = _plus.disabled
	_name_label.text = Catalog.ITEMS[selected].name
	var price := Market.total(_player,merchant.smith,buying,selected,1)
	var total := Market.total(_player,merchant.smith,buying,selected,count)
	var owned: int = _player.inventory[selected]
	_details.text = "%d Ouro por unidade   ·   Na mochila  %d" % [price,owned]
	if not buying and owned > 0 and Catalog.durability(selected) > 0:
		_details.text = "Na mochila  %d   ·   Durabilidade  %d/%d" % [owned,_player.wear.current(selected),Catalog.durability(selected)]
	_confirm.text = ("%s  ·  %d Ouro" % ["Comprar" if buying else "Vender",total])
	_confirm.disabled = available == 0 or (not buying and _player.inventory.gold+total > Market.MAX_CASH)
	_hint.text = ""
	if not buying and owned == 0:
		_hint.text = "Você não tem este item para vender."
	elif not buying and _confirm.disabled:
		_hint.text = "Deposite moedas no banco antes de vender."
	elif buying and owned > 0 and Catalog.kind(selected) in Catalog.UNIQUE_CRAFTS:
		_hint.text = "Você já tem esta ferramenta."
	elif buying and available == 0:
		_hint.text = "Ouro insuficiente. Venda itens para obter moedas."
	else:
		_hint.text = "Saldo após a troca  ·  %d Ouro" % (Market.funds(_player) + (-total if buying else total))


func receipt(delta: int) -> void:
	_speech.text = merchant.react(buying)
	var units := count
	_refresh_offers()
	_change(1)
	_hint.text = "%d × %s   ·   %+d Ouro" % [units,Catalog.ITEMS[selected].name,delta]


func _row(parent: Control) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",8)
	parent.add_child(row)
	return row


func _label(parent: Control, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.add_theme_color_override("font_color",color)
	label.add_theme_font_size_override("font_size",font_size)
	parent.add_child(label)
	return label


func _style(fill: Color, edge: Color, width := 1) -> StyleBoxFlat:
	var result := StyleBoxFlat.new()
	result.bg_color = fill
	result.border_color = edge
	result.set_border_width_all(width)
	result.set_corner_radius_all(6)
	result.content_margin_left = 9
	result.content_margin_right = 9
	return result


func _button(parent: Control, caption: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(42,36)
	button.add_theme_font_size_override("font_size",15)
	button.add_theme_stylebox_override("disabled",_style(Color("152026"),EDGE))
	button.add_theme_stylebox_override("focus",_style(Color.TRANSPARENT,Color("a1d3cb"),2))
	button.add_theme_stylebox_override("pressed",_style(Color("785734"),GOLD))
	_accent(button,false)
	button.pressed.connect(action)
	parent.add_child(button)
	return button


func _accent(button: Button, active: bool) -> void:
	button.add_theme_stylebox_override("normal",_style(GOLD if active else Color("20353c"),GOLD if active else EDGE))
	button.add_theme_stylebox_override("hover",_style(Color("ffe1aa") if active else Color("365158"),GOLD))
	button.add_theme_color_override("font_color",DARK if active else PALE)
	button.add_theme_color_override("font_hover_color",DARK if active else PALE)
