extends MarginContainer

signal content_submitted(payload: Dictionary)

const sb: String = "[b]"
const eb: String = "[/b]"
const si: String = "[i]"
const ei: String = "[/i]"

# MODULATES
var base_modulate: String = "ffffffff" #656565ff"
var purpple: String = "a18dceff" # a18dceff"

# Color("8200b2ff") TEMP a18dceff
const sdc: String = "[color=#0f67d084]"		# Color TAG CHAR
const stc: String = "[color=#4f9fabff]" 	# Color TAG NUMBER
const snc: String = "[color=#be9400ff]" 	# Color Dice NUMBER
const sadvc: String = "[color=#a18dceff]" 	# Color Dice ADVANTAGE
const ec: String = "[/color]"			 	# END COLOR

enum ContentType { RAW_MESSAGE, DICE_ROLL }

@onready var content: RichTextLabel = %Content
@onready var senders: TabContainer = $Body/Controls/Senders

@onready var d_4: Button = %D4
@onready var d_6: Button = %D6
@onready var d_8: Button = %D8
@onready var d_10: Button = %D10
@onready var d_12: Button = %D12
@onready var d_20: Button = %D20
@onready var d_100: Button = %D100

@onready var roll: Button = %Roll
@onready var reroll: Button = %Reroll
@onready var save: Button = %Save
@onready var clear: Button = %DiceClear
@onready var send_prompt: Button = %SendPrompt
@onready var prompt_clear: Button = %PromptClear
@onready var prompt: TextEdit = %Prompt


var rng := RandomNumberGenerator.new()
var dices_count: Dictionary = {
	"4": 0, "6": 0, "8": 0, "10": 0, "12": 0, "20": 0, "100": 0,
}
var dice_count_storage: Dictionary = {
	"4": 0, "6": 0, "8": 0, "10": 0, "12": 0, "20": 0, "100": 0,
}

var dice_advantages: Dictionary = {
	"4": false, "6": false, "8": false, "10": false, "12": false, "20": false, "100": false,
}

var dice_advantage_storage: Dictionary = {
	"4": false, "6": false, "8": false, "10": false, "12": false, "20": false, "100": false,
}

var is_lshift: bool = false


func _ready() -> void:
	await get_tree().process_frame
	
	rng.randomize()
	_update_senders_tab()
	_update_dice_modulates()
	d_4.gui_input.connect(_gui_update_dice.bind("4"))
	d_6.gui_input.connect(_gui_update_dice.bind("6"))
	d_8.gui_input.connect(_gui_update_dice.bind("8"))
	d_10.gui_input.connect(_gui_update_dice.bind("10"))
	d_12.gui_input.connect(_gui_update_dice.bind("12"))
	d_20.gui_input.connect(_gui_update_dice.bind("20"))
	d_100.gui_input.connect(_gui_update_dice.bind("100"))

	reroll.gui_input.connect(func(event: InputEvent):
		if not event is InputEventMouseButton:
			return
		var mouse_event: InputEventMouseButton = event as InputEventMouseButton
		if not mouse_event.pressed:
			return
		if mouse_event.button_index == MOUSE_BUTTON_RIGHT:
			dice_count_storage = _empty_dice_counts()
			dice_advantage_storage = _empty_dice_advantages()
			reroll.remove_theme_color_override("font_color")
			_update_dice_modulates()
		elif mouse_event.button_index == MOUSE_BUTTON_LEFT:
			_roll_dice_pool(dice_count_storage, dice_advantage_storage)
	)
	
	roll.pressed.connect(func():
		_roll_dice_pool(dices_count, dice_advantages)
		_clear_rolls()		
	)

	save.pressed.connect(func():
		dice_count_storage = dices_count.duplicate(true)
		dice_advantage_storage = dice_advantages.duplicate(true)
		content.append_text("Saved !")
		_update_senders_tab()
		_update_dice_modulates()
	)

	clear.pressed.connect(func():
		_clear_rolls()
	)	
	
	send_prompt.pressed.connect(_send_prompt)
	prompt.text_changed.connect(func():
		if not prompt_clear.visible:
			prompt_clear.show()
	)
	prompt_clear.pressed.connect(
		func():
			prompt.clear()
			prompt_clear.hide()
	)
	

var dt : String = ""
var d4: String = "[img=32 %s]res://assets/buttons/controls/icon/dice_4_b.svg[/img]"
var d6: String = "[img=32 %s]res://assets/buttons/controls/icon/dice_6_b.svg[/img]"
var d8: String = "[img=32 %s]res://assets/buttons/controls/icon/dice_8_b.svg[/img]"
var d10: String = "[img=32 %s]res://assets/buttons/controls/icon/dice_10_b.svg[/img]"
var d12: String = "[img=32 %s]res://assets/buttons/controls/icon/dice_12_b.svg[/img]"
var d20: String = "[img=32 %s]res://assets/buttons/controls/icon/dice_20_b.svg[/img]"
var d100: String = "[img=32 %s]res://assets/buttons/controls/icon/dice_100_b.svg[/img]"

func _assembly_content(dices: Dictionary, advantages: Dictionary):
	content.clear()
	
	for dice in dices.keys():
		var c : String = " color=#a18dceff" if advantages.get(dice, false) else ""
		match dice:
			"4": dt = d4 % c
			"6": dt = d6 % c
			"8": dt = d8 % c
			"10": dt = d10 % c
			"12": dt = d12 % c
			"20": dt = d20 % c
			"100": dt = d100 % c
			
		if dices[dice] > 0:
			content.append_text(
				"%s%s %s%s %s%s   " % 
				[
					dt,
					snc, dices[dice], ec,
					sadvc, ec,		
				]
			)
	_update_senders_tab()	


func _roll_dice_pool(dices: Dictionary, advantages: Dictionary) -> void:
	var dice_pool: Dictionary = {}
	var total := 0
	for dice in dices.keys():
		var count := int(dices[dice])
		if count <= 0:
			continue
		var sides := int(str(dice).trim_prefix("D"))
		var has_advantage := bool(advantages.get(dice, false))
		var bucket: Array[int] = []
		var individual_rolls: Array = []
		for _die_index in range(count):
			var faces: Array[int] = [rng.randi_range(1, sides)]
			if has_advantage:
				faces.append(rng.randi_range(1, sides))
			var result := faces[0]
			for face in faces:
				result = maxi(result, face)
			bucket.append(result)
			individual_rolls.append(faces)
			total += result
		dice_pool["d%s" % dice] = {
			"bucket": bucket,
			"adv": has_advantage,
			"rolls": individual_rolls,
		}
	if dice_pool.is_empty():
		return
		
	content_submitted.emit({
		"content_type": ContentType.DICE_ROLL,
		"content": {"total": total},
		"dice_pool": dice_pool,
	})


func _clear_rolls():
	content.clear()
	_update_senders_tab()
	for dice in dices_count.keys():
		dices_count[dice] = 0
		dice_advantages[dice] = false
	_update_dice_modulates()


func _update_senders_tab() -> void:
	senders.current_tab = 1 if not content.get_parsed_text().strip_edges().is_empty() else 0


func _send_prompt() -> void:
	var message := prompt.text
	if message.strip_edges().is_empty():
		return
		
	content_submitted.emit({
		"content_type": ContentType.RAW_MESSAGE,
		"content": message,
	})
	prompt.clear()
	prompt_clear.hide()
	

var roll_storage: String = "00be2cff"
func _update_dice_modulates() -> void:
	for dice in dice_advantages.keys():
		var button: Button = _get_dice_button(dice)
		if button:
			button.self_modulate = Color(purpple) if dice_advantages[dice] else Color(base_modulate)

	var has_saved_roll := false
	for count in dice_count_storage.values():
		if int(count) > 0:
			has_saved_roll = true
			break
	reroll.self_modulate = Color(roll_storage) if has_saved_roll else Color(base_modulate)


func _get_dice_button(dice: String) -> Button:
	match dice:
		"4": return d_4
		"6": return d_6
		"8": return d_8
		"10": return d_10
		"12": return d_12
		"20": return d_20
		"100": return d_100
	return null


func _empty_dice_counts() -> Dictionary:
	return {"4": 0, "6": 0, "8": 0, "10": 0, "12": 0, "20": 0, "100": 0}


func _empty_dice_advantages() -> Dictionary:
	return {"4": false, "6": false, "8": false, "10": false, "12": false, "20": false, "100": false}


func _gui_update_dice(event: InputEvent, dice: String):
	var shift_held: bool = false
	if event is InputEventMouseButton:
		shift_held = (event as InputEventMouseButton).shift_pressed
	if shift_held and event.is_action_pressed("mouse_left"):
		if dices_count[dice] > 0:
			dice_advantages[dice] = true
			_assembly_content(dices_count, dice_advantages)
	elif shift_held and event.is_action_pressed("mouse_right"):
		dice_advantages[dice] = false
		_assembly_content(dices_count, dice_advantages)
	elif event.is_action_pressed("mouse_left"):		
		dices_count[dice] += 1
		_assembly_content(dices_count, dice_advantages)
	elif event.is_action_pressed("mouse_right") and dices_count[dice] > 0:		
		dices_count[dice] -= 1
		if dices_count[dice] == 0:
			dice_advantages[dice] = false
		_assembly_content(dices_count, dice_advantages)
	_update_dice_modulates()
	

