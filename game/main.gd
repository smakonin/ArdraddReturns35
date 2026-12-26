extends Node2D
# Milestone 2: story, character creation, and Continue state.
# Original assets and text are source-derived; DOS palette/timing still require reference capture.
const TITLE = preload("res://art/title3.png")
const FRAME = preload("res://art/mains1.png")
const FRAME_BLINK = preload("res://art/mains1_blink.png")
const TITLE1 = preload("res://art/title1.png")
const TITLE2_PHASES = [preload("res://art/title2_00.png"), preload("res://art/title2_01.png"), preload("res://art/title2_02.png"), preload("res://art/title2_03.png"), preload("res://art/title2_04.png"), preload("res://art/title2_05.png"), preload("res://art/title2_06.png"), preload("res://art/title2_07.png"), preload("res://art/title2_08.png"), preload("res://art/title2_09.png"), preload("res://art/title2_10.png"), preload("res://art/title2_11.png"), preload("res://art/title2_12.png"), preload("res://art/title2_13.png"), preload("res://art/title2_14.png"), preload("res://art/title2_15.png")]
const TILES = preload("res://art/tiles1.png")
const STORY = preload("res://art/intro1.png")
const MAKE1 = preload("res://art/mkchr1.png")
const MAKE2 = preload("res://art/mkchr2.png")
const DOS_FONT = preload("res://art/font8x8.png")
const START := Vector2i(33, 33)
const BLOCKED := "ADNOPUVWXYZ"
const SIZE := 70
const STEP := 16
const MAP_ORIGIN := Vector2i(9, 9)
const SAVE_PATH := "user://ardradd-hero-v1.json"
const STORY_PAGES := [
	["It is now the","year 1021 and not","all is well...","","King Stephen has","been in power for","100 years since","the banishment","of Lord Ardradd"],
	["We thought he","would never come","back...","","But we were wrong","","So we call upon a","brave Hero to go","forth & kill him."],
	["One day while","visiting the","town of Amber you","see a sign that","says:","      WANTED","Any brave soul to","kill the evil Lord","Inquire at Castle"],
	["As you leave Amber","a thought of fame","and fortune rushes","through your mind,","a thought of","killing the evil","Lord Ardradd.","",""],
	["Entering the","Castle you meet","with the king.","He tells you of","your mission, and","then wishes you","","GOOD LUCK!!!",""]
]
const COLOR_SEQUENCE := [
	Color("#000000"),Color("#0000aa"),Color("#00aa00"),Color("#00aaaa"),
	Color("#aa0000"),Color("#aa00aa"),Color("#aa5500"),Color("#aaaaaa"),
	Color("#555555"),Color("#5555ff"),Color("#55ff55"),Color("#55ffff"),
	Color("#ff5555"),Color("#ff55ff"),Color("#ffff55"),Color.WHITE
]
const TOWN_TILES = preload("res://art/tiles2.png")
const BUBBLE_TILES = preload("res://art/tiles1_bubble.png")
const TOWN_BUBBLE_TILES = preload("res://art/tiles2_bubble.png")
const TOWN_BLOCKED := "ACDHKLMNOPRUVWXYZ"
const MAP_IDS := ["01","02","03","04","05","06","07","08","09","10","L1","L2","L3","L4"]
const ITEM_NAMES := ["","S Sword","Dagger","Shield","Spell Book","L Sword","Short Bow","Long Bow","Sling","M Dagger","M Sword","Cloth","Leather","Chain","Plate","Magical","Silver Key","Magic Gem","Lion's Sword","Mountain Remover","Urn of Power","Ring of Power","Finger o' Death","Staff o' Death","Staff o' Opening","Lock Picking Key","Nothing","Magic Stuff"]
const ENTRANCES := {
	"01:35:34":["E","03","E","The Castle"],
	"01:63:55":["E","04","E","Evil Castle"],
	"02:28:44":["E","05","E","Other Evil Castle"],
	"01:22:44":["F","09","FA","Amber"],
	"01:50:62":["F","09","FB","Bath"],
	"01:19:59":["F","09","FC","Done"],
	"01:4:51":["F","09","FD","Narcon"],
	"01:50:17":["F","10","FA","Rhohan"],
	"01:55:43":["F","10","FB","Evilen"],
	"01:17:39":["F","10","FC","Rhalha"],
	"01:36:12":["G","08","FC","Young One's Hut"],
	"01:25:67":["G","08","FD","A Hut"],
	"01:32:55":["K","06","K","Emerald Tower"],
	"01:70:70":["K","07","K","Lava Tower"],
	"01:29:25":["M","08","FA","Shrine of Im"],
	"01:33:41":["M","08","FB","Shrine of Om"]
}
var maps: Dictionary = {}
var world_info: Dictionary = {}
var command := ""
var look_offset := Vector2i.ZERO
var messages: Array[String] = []
var camp_timer := 0.0
var camp_outside := Vector2i.ZERO
var menu_selection := 0

var world: PackedByteArray
var fixture: Dictionary
var saved_slot: Dictionary
var current: Dictionary
var draft: Dictionary
var hero := START
var mode := "menu"
var intro_page := 0
var intro_elapsed := 0.0
var create_stage := 0
var hero_name := ""
var hero_sex := ""
var hero_role := ""
var phase := 0
var elapsed := 0.0
var blink_elapsed := 0.0
var blink := false
var opening_elapsed := 0.0
var opening_page := 0
var credit_pages: Array = []
var paused := false
var status := "Choose an option"
var prompt := ""
var font: Font = ThemeDB.fallback_font
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	for id in MAP_IDS:
		var data := FileAccess.get_file_as_bytes("res://art/world"+id.to_lower()+".map")
		if data.size()!=4900:
			push_error("Missing map: "+id)
			get_tree().quit(1)
			return
		maps[id]=data
	world=maps["01"]
	var decoded_combat=JSON.parse_string(FileAccess.get_file_as_string("res://art/combat_data.json"))
	if not decoded_combat is Array or decoded_combat.size()!=42:
		push_error("Missing original FAKEINT records")
		get_tree().quit(1)
		return
	combat_table=decoded_combat
	var decoded_draw=JSON.parse_string(FileAccess.get_file_as_string("res://art/dungeon_draw.json"))
	if not decoded_draw is Array or decoded_draw.size()!=34:
		push_error("Missing original dungeon DRAW table")
		get_tree().quit(1)
		return
	dungeon_draw=decoded_draw
	clear_monsters()
	var wi=JSON.parse_string(FileAccess.get_file_as_string("res://art/world_data.json"))
	if wi is Dictionary: world_info=wi
	fixture = read_slot("res://art/continue_slot.json")
	if world.size() != SIZE * SIZE or fixture.is_empty():
		push_error("Original map or Continue fixture is missing")
		get_tree().quit(1)
		return
	saved_slot = read_slot(SAVE_PATH)
	if saved_slot.is_empty():
		saved_slot = fixture.duplicate(true)
	credit_pages=JSON.parse_string(FileAccess.get_file_as_string("res://art/credits.json"))
	rng.randomize()
	if "--self-test" in OS.get_cmdline_user_args():
		self_test()
	queue_redraw()

func read_slot(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var decoded = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not decoded is Dictionary:
		return {}
	# Only the milestone's supported world/state format is accepted.
	for key in ["name","sex","role","world","city","str","dex","int","level","exp","hp","max_hp","mp","max_mp","gold","food","x","y","mode","inventory"]:
		if not decoded.has(key):
			return {}
	if decoded.role not in ["Wizard","Warrior"] or decoded.sex not in ["M","F"] or decoded.world not in ["01","02"] or decoded.city not in ["00","03","04","05","06","07","08","09","10","L1","L2","L3","L4"] or int(decoded.mode) not in [1,2,3]:
		return {}
	if decoded.city!="00" and (not decoded.has("entry_key") or decoded.entry_key not in ["E","K","FA","FB","FC","FD","DUNGEON"] or int(decoded.get("x2",0))<1 or int(decoded.get("y2",0))<1):
		return {}
	if int(decoded.mode)==2 and decoded.city!="00": return {}
	if int(decoded.mode)==3 and decoded.city not in ["05","L1","L2","L3","L4"]: return {}
	if str(decoded.city).begins_with("L") and (int(decoded.mode)!=3 or int(decoded.inventory.get("dungeon_level",0))!=int(str(decoded.city).substr(1))): return {}
	if int(decoded.x) < 1 or int(decoded.x) > 70 or int(decoded.y) < 1 or int(decoded.y) > 70:
		return {}
	return decoded

func write_slot(slot: Dictionary, path: String) -> bool:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(slot))
	f.close()
	return not read_slot(path).is_empty()

func tile_at(p: Vector2i) -> int:
	return world[posmod(p.y, SIZE) * SIZE + posmod(p.x, SIZE)]

func start_game() -> void:
	current=saved_slot.duplicate(true)
	hero=Vector2i(int(current.x)-1,int(current.y)-1)
	world=maps[current.world if current.city=="00" else current.city]
	phase=0
	elapsed=0.0
	blink=false
	blink_elapsed=0.0
	paused=false
	mode="game"
	command=""
	camp_timer=0.0
	messages.clear()
	clear_monsters()
	monster_turns=0
	hit_flash=0.0
	status="%s | World %s"%[current.role,current.world]
	advance_combat(true)
	queue_redraw()

func move_hero(delta: Vector2i) -> bool:
	if int(current.mode)==3: return dungeon_move(delta)
	var dest:=Vector2i(posmod(hero.x+delta.x,SIZE),posmod(hero.y+delta.y,SIZE))
	var glyph:=char(tile_display(dest))
	var blocked:=BLOCKED if current.city=="00" else TOWN_BLOCKED
	var direction:="North" if delta==Vector2i.UP else "South" if delta==Vector2i.DOWN else "West" if delta==Vector2i.LEFT else "East"
	if (int(current.mode)==2 and glyph!="A") or (int(current.mode)==1 and blocked.contains(glyph)):
		say(direction+" Blocked!")
		return false
	var previous:=hero
	set_hero_position(dest)
	say(direction)
	if int(current.mode)==1: hazard(glyph)
	if command!="dead":
		advance_combat(false,previous)
		if command!="dead": check_town_exit()
	return true

func start_intro() -> void:
	mode = "intro"
	intro_page = 0
	intro_elapsed = 0.0
	queue_redraw()

func advance_intro() -> void:
	intro_page += 1
	intro_elapsed = 0.0
	if intro_page >= STORY_PAGES.size():
		mode = "menu"
		status = "Choose an option"
	queue_redraw()

func start_make() -> void:
	mode = "make"
	create_stage = 0
	hero_name = ""
	hero_sex = ""
	hero_role = ""
	draft = {}
	queue_redraw()

func fresh_character(role: String, name: String, sex: String) -> Dictionary:
	var slot := fixture.duplicate(true)
	for key in slot:
		if typeof(slot[key]) in [TYPE_INT,TYPE_FLOAT]:
			slot[key] = 0
	for key in slot.inventory:
		slot.inventory[key] = 0
	slot.name = name
	slot.sex = sex
	slot.role = role
	slot.world = "01"
	slot.city = "00"
	slot.level = 1
	slot.hp = 100 if role == "Warrior" else 50
	slot.max_hp = slot.hp
	slot.mp = 0 if role == "Warrior" else 10
	slot.max_mp = slot.mp
	slot.gold = 150 if role == "Warrior" else 80
	slot.food = 5
	slot.armor = 26
	slot.weapon1 = 26
	slot.weapon2 = 3 if role == "Warrior" else 4
	slot.inventory["leather" if role == "Warrior" else "cloth"] = 1
	slot.inventory["short_sword" if role == "Warrior" else "dagger"] = 1
	# Original readied shield/spell book is distinct from its inventory flag.
	slot.x = 34
	slot.y = 34
	slot.mode = 1
	return slot

func roll_scores() -> void:
	draft.str = rng.randi_range(1,20)
	draft.dex = rng.randi_range(1,20)
	draft.int = rng.randi_range(1,20)

func creation_key(key: int, typed: String) -> void:
	match create_stage:
		0:
			if key in [KEY_ENTER,KEY_KP_ENTER]:
				create_stage = 1
			elif key == KEY_BACKSPACE:
				hero_name = hero_name.left(maxi(hero_name.length()-1,0))
			elif typed.length() == 1 and "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789 ".contains(typed) and hero_name.length() < 10:
				hero_name += typed
		1:
			if typed in ["M","F"]:
				hero_sex = typed
				create_stage = 2
		2:
			if typed in ["1","2"]:
				hero_role = "Wizard" if typed == "1" else "Warrior"
				create_stage = 3
		3:
			if typed == "Y":
				draft = fresh_character(hero_role,hero_name,hero_sex)
				roll_scores()
				create_stage = 4
			elif not typed.is_empty():
				start_make()
		4:
			if typed == "N":
				create_stage = 5
			elif not typed.is_empty() or key in [KEY_ENTER,KEY_KP_ENTER]:
				roll_scores()
		5:
			if typed == "N":
				mode = "menu"
				status = "Character not saved"
			elif typed == "Y":
				if write_slot(draft,SAVE_PATH):
					saved_slot = draft.duplicate(true)
					mode = "menu"
					status = "Character saved locally; C to Continue"
				else:
					status = "Save failed; try again or press N"
	queue_redraw()

func start_opening() -> void:
	mode="opening"
	opening_page=0
	opening_elapsed=0.0
	queue_redraw()

func advance_opening() -> void:
	opening_page+=1
	opening_elapsed=0.0
	if opening_page>=credit_pages.size()+2: start_intro()
	queue_redraw()

func draw_opening() -> void:
	if opening_page==0:
		draw_texture(TITLE1,Vector2.ZERO)
		var steps:=clampi(int(opening_elapsed*45),0,58)
		for i in range(steps):
			var y:=108-i
			for point in [Vector2(63,y),Vector2(64,y-2),Vector2(65,y)]:
				draw_rect(Rect2(point,Vector2.ONE),COLOR_SEQUENCE[14])
		if steps==58:
			for y in range(48,51):
				for x in [63,65]: draw_rect(Rect2(x,y,1,1),COLOR_SEQUENCE[14])
			for l in [[10,10,62,44,10],[11,9,62,43,9],[12,9,62,42,12],[118,12,67,43,2],[118,11,66,43,1],[118,10,66,42,4]]:
				draw_line(Vector2(l[0],l[1]),Vector2(l[2],l[3]),COLOR_SEQUENCE[l[4]],1)
	elif opening_page==1:
		draw_texture(TITLE2_PHASES[clampi(int(opening_elapsed*7),0,15)],Vector2.ZERO)
	else:
		var lines: Array=credit_pages[opening_page-2]
		var step:=clampi(int(minf(opening_elapsed,3.0-opening_elapsed)*30),0,15)
		for i in range(4):
			var line:=str(lines[i])
			dos_text(11+i,20-int(round(float(line.length())/2.0+0.5)),line,COLOR_SEQUENCE[step])
	footer("Original 1991 opening","F1: menu   /   Any key or click: next")

func _process(delta: float) -> void:
	if mode=="opening":
		opening_elapsed+=delta
		if opening_elapsed>3.0: advance_opening()
		queue_redraw()
	if mode in ["intro","conclusion"] and intro_elapsed < 0.55:
		intro_elapsed += delta
		queue_redraw()
	if hit_flash>0.0:
		hit_flash=maxf(0.0,hit_flash-delta)
		queue_redraw()
	if mode=="game" and camp_timer>0.0:
		camp_timer-=delta
		if camp_timer<=0.0: finish_camp()
	if mode == "game" and not paused:
		elapsed += delta
		blink_elapsed += delta
		if blink_elapsed>=1.0:
			blink_elapsed=fmod(blink_elapsed,1.0)
			blink=not blink
			queue_redraw()
		if elapsed >= 0.22:
			elapsed = fmod(elapsed,0.22)
			phase = (phase+1)%4
			queue_redraw()

func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed:
		return
	var key: int = event.keycode
	var typed := char(event.unicode).to_upper() if event.unicode > 0 else ""
	if mode == "menu":
		if event.echo: return
		match key:
			KEY_C,KEY_ENTER,KEY_KP_ENTER: start_game()
			KEY_I: start_intro()
			KEY_F2: start_opening()
			KEY_M: start_make()
			KEY_Q:
				mode = "quit"
				queue_redraw()
		return
	if mode=="opening":
		if event.echo: return
		if key==KEY_F1: mode="menu"; queue_redraw()
		else: advance_opening()
		return
	if mode == "quit":
		mode = "menu"
		queue_redraw()
		return
	if mode == "intro":
		if not event.echo:
			advance_intro()
		return
	if mode=="conclusion":
		if not event.echo: advance_conclusion()
		return
	if mode == "make":
		if not event.echo or create_stage == 0: creation_key(key,typed)
		return
	if mode=="inventory":
		if not event.echo: mode="game"; queue_redraw()
		return
	if command=="camp": return
	if command=="dead":
		if not event.echo: restore_life()
		return
	if command in ["save","exit"]:
		if not event.echo: handle_quit(typed)
		return
	if command.begins_with("ready"):
		if not event.echo: ready_key(key,typed)
		return
	if command.begins_with("shop_"):
		if not event.echo: shop_key(key,typed)
		return
	if command=="boss_defeated":
		if not event.echo: begin_conclusion()
		return
	if command in ["use_item","riddle"]:
		if not event.echo: use_key(key,typed)
		return
	if command in ["spells","spell_money"]:
		if not event.echo: spells_key(key,typed)
		return
	if command in ["look","talk","attack"]:
		var limit:=attack_range if command=="attack" else 4
		match key:
			KEY_UP: look_offset.y=maxi(-limit,look_offset.y-1)
			KEY_DOWN: look_offset.y=mini(limit,look_offset.y+1)
			KEY_LEFT: look_offset.x=maxi(-limit,look_offset.x-1)
			KEY_RIGHT: look_offset.x=mini(limit,look_offset.x+1)
			KEY_ENTER,KEY_KP_ENTER:
				if command=="look": finish_look()
				elif command=="attack": finish_attack()
				else: finish_talk()
			KEY_L:
				if command=="look": finish_look()
			KEY_T:
				if command=="talk": finish_talk()
			KEY_A:
				if command=="attack": finish_attack()
			KEY_ESCAPE,KEY_SPACE:
				if command=="attack": finish_attack(true)
				else: command=""; say("NOT!!!")
		queue_redraw()
		return
	match key:
		KEY_UP: move_hero(Vector2i.UP)
		KEY_DOWN: move_hero(Vector2i.DOWN)
		KEY_LEFT: move_hero(Vector2i.LEFT)
		KEY_RIGHT: move_hero(Vector2i.RIGHT)
		KEY_SPACE: pass_turn()
		KEY_E:
			if not event.echo: enter_place()
		KEY_H:
			if not event.echo: begin_camp()
		KEY_L:
			if not event.echo: begin_look()
		KEY_I:
			if not event.echo: open_inventory()
		KEY_Q:
			if not event.echo: begin_quit()
		KEY_U:
			if not event.echo: use_terrain()
		KEY_R:
			if not event.echo:
				if int(current.quest7)<69: command="ready_root"; menu_selection=0; queue_redraw()
				else: say("You can't ready!"); advance_combat(true)
		KEY_A:
			if not event.echo: begin_attack()
		KEY_C:
			if not event.echo: begin_spells()
		KEY_T:
			if not event.echo: begin_talk()
		KEY_P:
			if not event.echo:
				paused=not paused
				status="Water paused" if paused else "Water resumed"
				queue_redraw()
		KEY_ESCAPE: mode="menu"; queue_redraw()

# Native screen coordinates, preserving GAME.BAS priority and triangular sectors.
func mouse_action(p: Vector2) -> String:
	var x:=p.x
	var y:=p.y
	if x>=9 and x<=150 and y>=164 and y<=188: return "quit"
	if x>=164 and x<=308 and y>=9 and y<=84: return "inventory"
	if y>=9 and y<=73 and x>=9+(y-9) and x<=151-(y-9): return "up"
	if y>=89 and y<=151 and x>=9+absf(y-151) and x<=151-absf(y-151): return "down"
	if x>=9 and x<=73 and y>=9+(x-9) and y<=151-(x-9): return "left"
	if x>=89 and x<=151 and y>=9+absf(x-151) and y<=151-absf(x-151): return "right"
	return "pass"

func open_inventory() -> void:
	say("Inventory")
	mode="inventory"
	queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	# Godot's default touchscreen-to-mouse emulation handles taps once.
	if not (event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed):
		return
	var p: Vector2 = event.position
	if mode == "menu":
		if p.y>=200: start_opening()
		elif p.y >= 108 and p.y < 139: start_make()
		elif p.y >= 139 and p.y < 167: start_intro()
		elif p.y >= 167 and p.y < 200: start_game()
	elif mode=="opening":
		advance_opening()
	elif mode == "intro":
		advance_intro()
	elif mode=="conclusion":
		advance_conclusion()
	elif mode == "quit":
		mode="menu"
		queue_redraw()
	elif mode=="inventory":
		mode="game"
		queue_redraw()
	elif mode=="game" and command=="":
		var action: String=mouse_action(p) if p.y<200 else ["left","up","down","right","quit"][clampi(int(p.x/64),0,4)]
		match action:
			"left": move_hero(Vector2i.LEFT)
			"up": move_hero(Vector2i.UP)
			"down": move_hero(Vector2i.DOWN)
			"right": move_hero(Vector2i.RIGHT)
			"quit": begin_quit()
			"inventory": open_inventory()
			"pass": pass_turn()

# QuickBASIC SCREEN 7 text grid: 40 columns by 25 rows, 8x8 glyphs.
func dos_text(row: int,col: int,content: String,color: Color=Color.WHITE,opaque: bool=true) -> void:
	for i in range(mini(content.length(),41-col)):
		var g := content.unicode_at(i)
		if g > 127: g = 63
		var origin := Vector2((col-1+i)*8,(row-1)*8)
		if opaque:
			draw_rect(Rect2(origin,Vector2(8,8)),Color.BLACK)
		draw_texture_rect_region(DOS_FONT,Rect2(origin,Vector2(8,8)),Rect2((g%16)*8,int(g/16.0)*8,8,8),color)

func footer(line1: String,line2: String="") -> void:
	draw_rect(Rect2(0,200,320,24),Color("#141827"))
	draw_string(font,Vector2(7,210),line1,HORIZONTAL_ALIGNMENT_LEFT,-1,9,Color("#e0e8ed"))
	draw_string(font,Vector2(7,221),line2,HORIZONTAL_ALIGNMENT_LEFT,-1,8,Color("#b7cce2"))

func draw_creation() -> void:
	match create_stage:
		0,1,2,3:
			draw_texture(MAKE1,Vector2.ZERO)
			dos_text(11,24,hero_name+" ".repeat(maxi(0,10-hero_name.length())))
			if create_stage == 0 and hero_name.length()<10:
				dos_text(11,24+hero_name.length(),"_")
			if not hero_sex.is_empty():
				dos_text(13,29,"Male  " if hero_sex=="M" else "Female")
			if not hero_role.is_empty():
				dos_text(17 if hero_role=="Wizard" else 18,5,"X")
			var boxes := [Rect2(25,74,258,18),Rect2(25,92,258,16),Rect2(25,108,258,40),Rect2(25,148,258,15)]
			draw_rect(boxes[create_stage],Color("#aa0000"),false,1)
			var instructions := ["Type name (10 characters); Enter","Sex: M or F","1 Wizard  /  2 Warrior","Y to accept  /  N to start over"]
			footer("Make a Hero",instructions[create_stage])
		4:
			draw_texture(MAKE2,Vector2.ZERO)
			dos_text(10,21,str(draft.level))
			dos_text(11,21,str(draft.exp))
			dos_text(12,21,str(draft.hp))
			dos_text(13,21,str(draft.mp))
			dos_text(14,21,str(draft.gold))
			dos_text(15,21,str(draft.food))
			dos_text(11,28,"Leather" if draft.role=="Warrior" else "Cloth")
			dos_text(13,28,"S Sword" if draft.role=="Warrior" else "Dagger")
			dos_text(15,28,"Shield" if draft.role=="Warrior" else "Spell Book")
			dos_text(12,9,"%2d"%int(draft.str))
			dos_text(13,9,"%2d"%int(draft.dex))
			dos_text(14,9,"%2d"%int(draft.int))
			footer("Ability scores: 1-20 each","Y: reroll  /  N: accept this roll")
		5:
			dos_text(10,8,"Save this Character? (Y/N)")
			footer("Save the new browser-local character", "Y: save  /  N: keep previous character")

func draw_game() -> void:
	draw_texture(FRAME_BLINK if blink else FRAME,Vector2.ZERO)
	if int(current.mode)==3: render_dungeon()
	else:
		for j in range(9):
			for i in range(9):
				var offset:=Vector2i(i-4,j-4)
				var g:=tile_display(hero+offset)
				if i==4 and j==4:
					g=73 if int(current.mode)==2 else (79 if current.role=="Wizard" else 80)
				var idx:=g-65
				if idx<0 or idx>=26: continue
				var row: int = phase + (4 if blink else 0)
				var target:=Rect2(Vector2(MAP_ORIGIN+Vector2i(i*STEP,j*STEP)),Vector2(STEP,STEP))
				var cursor:=(command in ["look","talk","attack"] and look_offset==offset) or (hit_flash>0.0 and flash_offset==offset and int(hit_flash*40)%2==0)
				var atlas: Texture2D=(BUBBLE_TILES if cursor else TILES) if current.city=="00" else (TOWN_BUBBLE_TILES if cursor else TOWN_TILES)
				draw_texture_rect_region(atlas,target,Rect2(idx*STEP,row*STEP,STEP,STEP))
	# Source GAME2.BAS MainStats and GAME.BAS startup placements.
	dos_text(3,22,"Name: "+str(current.name))
	dos_text(4,22,("Male    " if current.sex=="M" else "Female  ")+str(current.role))
	dos_text(5,22,"Strength.......%2d"%int(current.str))
	dos_text(6,22,"Dexterity......%2d"%int(current.dex))
	dos_text(7,22,"Intelligence...%2d"%int(current.int))
	dos_text(8,22,"Lvl  %2d  Exp %4d"%[int(current.level),int(current.exp)])
	dos_text(9,22,"Hp %4d  Mp   %3d"%[int(current.hp),int(current.mp)])
	dos_text(10,22,"F  %4d  Gp $%3d"%[int(current.food),int(current.gold)])
	dos_text(22,3,"  Quikk Quest 1 ")
	dos_text(23,3," Ardradd Returns")
	if command in ["use_item","riddle"]:
		draw_use()
	elif command in ["spells","spell_money"]:
		draw_spells()
	elif command.begins_with("shop_"):
		draw_shop()
	elif command.begins_with("ready"):
		var list:=ready_choices()
		dos_text(14,22,"Ready List:")
		for i in range(list.size()): dos_text(16+i,22,str(list[i]),Color("#aa0000") if menu_selection==i else Color.WHITE)
	else:
		for i in range(messages.size()): dos_text(25-messages.size()+i,21,messages[i])
	draw_colored_polygon(PackedVector2Array([Vector2(161,193),Vector2(167,196),Vector2(161,199)]),Color("#0000aa"))
	draw_rect(Rect2(0,200,320,24),Color("#141827"))
	var labels:=["Left","Forward","Back","Right","Save/Quit"] if int(current.mode)==3 else ["West","North","South","East","Save/Quit"]
	for k in range(5):
		draw_rect(Rect2(k*64+1,201,62,12),Color("#293345"))
		draw_string(font,Vector2(k*64+5,210),labels[k],HORIZONTAL_ALIGNMENT_LEFT,-1,9,Color.WHITE)
	var hint: String="Facing "+str(FACING_NAMES[facing()])+"  U Ladder/Chest  C Cast  I Inv  H Camp  Q Save" if int(current.mode)==3 else "A Attack  C Cast  E Enter  L Look  T Talk  H Camp  I Inv  R Ready  U Use  Q Save"
	draw_string(font,Vector2(5,221),hint,HORIZONTAL_ALIGNMENT_LEFT,-1,8,Color("#b7cce2"))

func _draw() -> void:
	draw_rect(Rect2(0,0,320,224),Color.BLACK)
	match mode:
		"menu":
			draw_texture(TITLE,Vector2.ZERO)
			footer("35th Anniversary Edition  |  F2 / click here: opening", "M: Make a Hero | I: Introduction | C: Continue | Q: Quit")
		"opening": draw_opening()
		"intro":
			draw_texture(STORY,Vector2.ZERO)
			var ci := clampi(int(intro_elapsed*30.0),0,15)
			for i in range(9):
				dos_text(8+i,12,STORY_PAGES[intro_page][i],COLOR_SEQUENCE[ci])
			footer("Introduction %d / 5"%(intro_page+1),"Any key / click: continue")
		"make": draw_creation()
		"conclusion": draw_conclusion()
		"game": draw_game()
		"inventory": draw_inventory()
		"quit":
			footer("End of session","Press any key or click to return to menu")

func say(line: String) -> void:
	var remainder:=line
	while remainder.length()>20:
		var cut:=remainder.rfind(" ",20)
		if cut<=0: cut=20
		messages.append(remainder.left(cut))
		remainder=remainder.substr(cut).strip_edges()
	messages.append(remainder)
	while messages.size()>12: messages.pop_front()
	status=line
	queue_redraw()

func set_hero_position(p: Vector2i) -> void:
	hero=Vector2i(posmod(p.x,SIZE),posmod(p.y,SIZE))
	current.x=hero.x+1
	current.y=hero.y+1

func set_map(id: String) -> void:
	if id in ["01","02","05"]: clear_monsters()
	world=maps[id]
	queue_redraw()

func town_location(key: String) -> Array:
	for loc in world_info.locations:
		if loc.key==key: return loc.coords
	return []

func tile_display(p: Vector2i) -> int:
	var x:=posmod(p.x,SIZE)+1
	var y:=posmod(p.y,SIZE)+1
	var city:=str(current.get("city","00"))
	if ship_overlay(p): return 73
	var mob:=monster_overlay(p)
	if mob>=0: return mob
	var ck:="%s:%d:%d"%[city,x,y]
	if CHESTS.has(ck) and int(current[CHESTS[ck]])<67: return 84
	if city=="04":
		if x==34 and y==63 and int(current.quest4)<69: return 86
		if x==26 and y==62 and int(current.quest4)<89: return 84
	elif city=="05":
		if x==35 and y==58 and int(current.quest6)<99: return 86
		if x==35 and y==11 and int(current.quest7)<99: return 85
	elif city=="08" and x==51 and y==56 and int(current.quest5)<67: return 84
	elif city=="00" and current.world=="01":
		if x==38 and y==4 and int(current.quest3)==99: return 66
		pass
	return tile_at(p)

func enter_place() -> bool:
	if current.city!="00":
		say("Not Here!")
		return false
	var glyph:=char(tile_display(hero))
	if int(current.mode)==2 or glyph=="I": return board_or_disembark()
	if glyph=="J": return dungeon_enter(str(DUNGEON_NAMES.get("%s:%d:%d"%[current.world,hero.x+1,hero.y+1],"")))
	var k:="%s:%d:%d"%[current.world,hero.x+1,hero.y+1]
	if not ENTRANCES.has(k) or ENTRANCES[k][0]!=glyph:
		say("Please, no out of body experiences!")
		return false
	var entry: Array=ENTRANCES[k]
	if current.world=="02" and int(current.quest5)<99:
		say("The castle is locked!")
		return false
	if glyph=="M":
		if int(current.quest2)<=67:
			say("The doors to the Shrines are LOCKED!!!")
			return false
		if (entry[2]=="FA" and current.role!="Warrior") or (entry[2]=="FB" and current.role!="Wizard"):
			say("NOT ALLOWED!!!")
			return false
	var loc:=town_location(entry[2])
	if loc.size()!=6: return false
	current.x2=hero.x+1
	current.y2=hero.y+1
	current.city=entry[1]
	current.entry_key=entry[2]
	set_map(current.city)
	set_hero_position(Vector2i(int(loc[4])-1,int(loc[5])-1))
	say("Welcome to:")
	say(entry[3])
	return true

func exit_town() -> void:
	var outside:=Vector2i(int(current.x2)-1,int(current.y2)-1)
	current.city="00"
	current.entry_key=""
	current.mode=1
	current.inventory.dungeon_level=0
	set_map(current.world)
	set_hero_position(outside)
	say("Leaving...")

func check_town_exit() -> void:
	if current.city=="00" or camp_timer>0.0: return
	var loc:=town_location(str(current.get("entry_key","")))
	if loc.size()!=6: return
	var x:=hero.x+1
	var y:=hero.y+1
	# Normalize legacy 71..74 coordinates to the original physical map cell.
	if x==posmod(int(loc[0])-1,70)+1 or x==posmod(int(loc[2])-1,70)+1 or y==posmod(int(loc[1])-1,70)+1 or y==posmod(int(loc[3])-1,70)+1:
		exit_town()

func hazard(glyph: String) -> void:
	if glyph=="S" or (glyph=="L" and current.city=="00"):
		current.hp=maxi(0,int(current.hp)-5)
		if current.hp==0:
			command="dead"
			say("You are dead!")
			say("Press a key...")

func restore_life() -> void:
	sink_ship()
	current.mode=1
	current.inventory.dungeon_level=0
	current.hp=1
	current.world="01"
	current.city="03"
	current.entry_key="E"
	current.x2=35
	current.y2=34
	var thresholds: Dictionary={2:201,3:601,4:1101,5:1501,6:2301,7:3001,8:4001,9:5001,10:7001}
	if thresholds.has(int(current.level)): current.exp=thresholds[int(current.level)]
	clear_monsters()
	set_map("03")
	set_hero_position(Vector2i(34,12))
	command=""
	say("You're Alive!!!")
	say("Do be more careful!!!")

func pass_turn() -> void:
	say("Pass")
	if int(current.mode)==3: return
	if current.city in ["00","05"]: advance_combat(true)
	else: hazard(char(tile_display(hero)))

func begin_look() -> void:
	command="look"
	look_offset=Vector2i.ZERO
	say("Look....")

func finish_look() -> void:
	var g:=tile_display(hero+look_offset)-65
	var item: String="Yourself!" if look_offset==Vector2i.ZERO else str(world_info.look[g+(0 if current.city=="00" else 26)])
	command=""
	say("You see "+item)

func begin_camp() -> void:
	if int(current.food)<=0:
		say("Need food!")
		advance_combat(true)
		return
	if int(current.mode)==3:
		command="camp"
		camp_timer=0.8
		speech(["Hold up & Camp","ZZZZZZZZZZZ..."])
		return
	if int(current.mode)!=1 or current.city!="00" or char(tile_display(hero)) not in ["B","C"]:
		say("Can't sleep here!")
		advance_combat(true)
		return
	camp_outside=hero
	current.x2=hero.x+1
	current.y2=hero.y+1
	current.city="10"
	set_map("10")
	set_hero_position(Vector2i(54,59))
	camp_timer=0.8
	command="camp"
	say("Hold up & Camp")
	say("ZZZZZZZZZZZ...")

func finish_camp() -> void:
	current.hp=mini(int(current.max_hp),int(current.hp)+int(int(current.max_hp)/3.0))
	current.mp=mini(int(current.max_mp),int(current.mp)+int(int(current.max_mp)/3.0))
	current.food=maxi(0,int(current.food)-1)
	if int(current.mode)==3:
		command=""
		camp_timer=0.0
		say("About time you awoke!")
		return
	current.city="00"
	set_map(current.world)
	set_hero_position(camp_outside)
	command=""
	camp_timer=0.0
	say("About time you awoke!")
	advance_combat(true)

func begin_quit() -> void:
	command="save"
	say("Save Game? (Y/N)")

func handle_quit(answer: String) -> void:
	if answer not in ["Y","N"]: return
	if command=="save":
		if answer=="Y":
			if write_slot(current,SAVE_PATH):
				saved_slot=current.duplicate(true)
				say("Game saved.")
			else:
				say("Save failed; retry?")
				return
		command="exit"
		say("Exit to DOS? (Y/N)")
	elif command=="exit":
		command=""
		if answer=="Y": mode="quit"
		queue_redraw()

func use_terrain() -> void:
	var glyph:=char(tile_display(hero))
	if int(current.mode)==2:
		say("Not here!")
		return
	if int(current.mode)==3 and use_dungeon(glyph): return
	if int(current.mode)==1 and current.city=="05" and hero in [Vector2i(34,55),Vector2i(34,16)] and glyph in ["E","F"]:
		var up:=hero.y==55
		current.mode=3
		current.facing=0
		set_hero_position(Vector2i(34,32 if up else 39))
		say("Climb up!" if up else "Climb down!")
		return
	if current.city!="00" and glyph in ["E","F"]:
		var ladder: Dictionary={}
		if current.get("entry_key","")=="E" and current.city!="05":
			ladder={"35:56":[35,33],"35:40":[35,17],"35:33":[35,56],"35:17":[35,40]}
		elif current.get("entry_key","")=="K":
			ladder={"19:10":[43,12],"43:10":[19,30],"19:28":[43,30],"43:28":[19,48],"19:46":[43,48],"43:12":[19,10],"19:30":[43,10],"43:30":[19,28],"19:48":[43,28],"43:48":[19,46]}
		var k:="%d:%d"%[hero.x+1,hero.y+1]
		if ladder.has(k):
			var p: Array=ladder[k]
			set_hero_position(Vector2i(int(p[0])-1,int(p[1])-1))
			say("Climb up!" if glyph=="E" else "Climb down!")
			return
	if current.city=="00" and glyph=="H":
		if int(current.quest1)!=99:
			say("For SOME reason the gates do not work!!!")
			return
		for loc in world_info.locations:
			if not str(loc.key).begins_with("H"): continue
			var c: Array=loc.coords
			var a:=Vector2i(posmod(int(c[0])-1,70),posmod(int(c[1])-1,70))
			var b:=Vector2i(posmod(int(c[2])-1,70),posmod(int(c[3])-1,70))
			if hero!=a and hero!=b: continue
			if loc.key=="H12":
				if int(current.quest4)!=99:
					say("The power has been drained from this gate!!!")
					return
				current.world="02" if hero==a else "01"
				set_map(current.world)
			set_hero_position(b if hero==a else a)
			say("Zap!!!")
			return
	if current.city!="00" and glyph=="T":
		if current.city=="08" and current.get("entry_key","")=="FD":
			current.quest5=67
			say("You open the Chest")
			return
		if current.city=="04":
			current.quest4=89
			say("You open the Chest")
			return
	if int(current.mode)==1 or (int(current.mode)==3 and glyph=="Q"):
		begin_use_item()
	else: say("Not here!")

func ready_choices() -> Array:
	var inv: Dictionary=current.inventory
	if command=="ready_root": return ["1 Ready Weapon","2 Ready Armor","3 Exit List"]
	if command=="ready_weapon":
		return ["Short Sword" if current.role=="Warrior" and int(inv.short_sword)>0 else "----------","Dagger" if int(inv.dagger)>0 else "----------","Long Sword" if current.role=="Warrior" and int(inv.long_sword)>0 else "----------","Short Bow" if current.role=="Warrior" and int(inv.bow)>0 else "----------","Long Bow" if current.role=="Warrior" and int(inv.long_bow)>0 else "----------","Sling" if int(inv.sling)>0 else "----------"]
	return ["Cloth" if int(inv.cloth)>0 else "----------","Leather" if int(inv.leather)>0 else "----------","Chain Mail" if current.role=="Warrior" and int(inv.chain_mail)>0 else "----------","Plate Mail" if current.role=="Warrior" and int(inv.plate_mail)>0 else "----------"]

func ready_key(key: int,typed: String) -> void:
	var choices:=ready_choices()
	if key==KEY_ESCAPE:
		command="" if command=="ready_root" else "ready_root"
		menu_selection=0
	elif key==KEY_UP: menu_selection=posmod(menu_selection-1,choices.size())
	elif key==KEY_DOWN: menu_selection=posmod(menu_selection+1,choices.size())
	elif key in [KEY_ENTER,KEY_KP_ENTER] or (typed.is_valid_int() and int(typed)>=1 and int(typed)<=choices.size()):
		var idx:=menu_selection if key in [KEY_ENTER,KEY_KP_ENTER] else int(typed)-1
		if command=="ready_root":
			command=["ready_weapon","ready_armor",""][idx]
			menu_selection=0
		else:
			if choices[idx]!="----------":
				if command=="ready_weapon": current.weapon1=[1,2,5,6,7,8][idx]
				else: current.armor=[11,12,13,14][idx]
				say("Readied "+str(choices[idx]))
			command="ready_root"
			menu_selection=0
	if command=="": advance_combat(true)
	queue_redraw()

func draw_inventory() -> void:
	var rows: Array=world_info.inventory
	for i in range(rows.size()): dos_text(i+1,1,str(rows[i]),Color("#555555"))
	dos_text(1,15,str(current.name))
	dos_text(4,12,ITEM_NAMES[clampi(int(current.weapon1),0,27)])
	dos_text(5,12,ITEM_NAMES[clampi(int(current.weapon2),0,27)])
	dos_text(6,12,ITEM_NAMES[clampi(int(current.armor),0,27)])
	var weapons:=["short_sword","dagger","long_sword","bow","long_bow","sling"]
	for i in range(weapons.size()): dos_text(9+i,16," "+str(int(current.inventory[weapons[i]])))
	var armors:=["cloth","leather","chain_mail","plate_mail"]
	for i in range(armors.size()): dos_text(17+i,16," "+str(int(current.inventory[armors[i]])))
	var items: Array=[]
	for pair in [["quest1",67,18],["quest1",69,17],["quest2",67,16],["quest3",67,20],["quest3",69,19],["quest4",67,22],["quest4",89,21],["quest5",67,24],["quest6",67,25],["quest6",69,23],["quest7",67,27]]:
		if int(current[pair[0]])==pair[1]: items.append(pair[2])
	for i in range(items.size()): dos_text(4+i,23,ITEM_NAMES[items[i]])
	var pixels: PackedByteArray=maps[current.world]
	var indices: Array=[1,2,10,7,15,15,15,15,8,15,15,9,15,15,8,8,16,17,4,0,0,0,0,0,0,0]
	for y in range(70):
		for x in range(70):
			var ci:=clampi(int(indices[pixels[y*70+x]-65]),0,15)
			draw_rect(Rect2(186+x,86+y,1,1),COLOR_SEQUENCE[ci])
	var pos:=hero if current.city=="00" else Vector2i(int(current.x2)-1,int(current.y2)-1)
	draw_rect(Rect2(186+pos.x,86+pos.y,1,1),COLOR_SEQUENCE[8])
	dos_text(21,25,"Allasia" if current.world=="01" else "The Sun")
	footer("Inventory","Any key / click to return")

# Milestone 4: the original Talking / TheNews and store menus.
# Dialog is scoped by map, entrance identity, tile and (for merchants) position.
const SHOP_LOCATIONS := {
	"09:27:12":"diner","09:8:12":"inn","09:14:5":"armor","09:20:5":"weapon",
	"09:66:29":"diner","09:60:4":"pub","09:47:4":"inn","09:27:63":"diner",
	"09:31:39":"armor","09:63:55":"pub","09:44:60":"armor","09:45:48":"weapon","09:58:44":"ship",
	"10:9:6":"diner","10:9:15":"pub","10:62:28":"diner","10:45:28":"armor",
	"10:45:8":"weapon","10:29:41":"diner","10:10:62":"pub","10:26:52":"inn"
}
const ARMOR_CATALOG := [
	["Cloth","cloth",100,75,11],["Leather","leather",250,200,12],
	["Chain Mail","chain_mail",400,300,13],["Plate Mail","plate_mail",500,450,14]
]
const WEAPON_CATALOG := [
	["Short Sword","short_sword",50,20,1],["Dagger","dagger",25,5,2],
	["Long Sword","long_sword",75,20,5],["Short Bow","bow",50,15,6],
	["Long Bow","long_bow",100,23,7],["Sling","sling",50,7,8]
]
const PUB_TOPICS := ["The Gates","The Shrines","An Abandon Hut","Magic Stuff","The Lava Sea","Evil Jesters","Sir Kelemore","Exit this List"]
const PUB_NEWS := [
	["when Excalibor was","talking about them!"],
	["when Excavior was","talking about them!"],
	["when I overheard","a person say there","was something very","interesting in the","Hut on the Southern","Island!"],
	["when I overheard a","person say that you","can only survive an","attack by Ardradd","if you wear it!"],
	["when I overheard","a person say that","you must use the","gate in the moun-","tains to get there!"],
	["when Dranctack was","talking about them!"],
	["when I overheard","a person say that","he is lost in the","Dungeon of No Echo!"]
]
var shop_kind := ""
var shop_price := 0
var shop_lines: Array = []
var shop_options: Array = []

func speech(lines: Array) -> void:
	for line in lines: say(str(line))

func begin_talk() -> void:
	command="talk"
	look_offset=Vector2i.ZERO
	say("Talk....")

func finish_talk() -> void:
	var p:=hero+look_offset
	var g:=char(tile_display(p))
	command=""
	if look_offset==Vector2i.ZERO: return
	talk_to(g,Vector2i(posmod(p.x,70)+1,posmod(p.y,70)+1))

func talk_to(g: String, p: Vector2i) -> void:
	var city:=str(current.city)
	var entry:=str(current.get("entry_key",""))
	match g:
		"X":
			if city!="00":
				speech(["The Guard says:","Leave or be","arrested for","loitering!"] if city=="10" and entry=="FB" else ["The Guard says:","Can't you see","I'm busy!"])
		"V":
			if city=="04": speech(["Evil Jester #1 says","You will never","kill me, ha! ha!"])
			elif city=="05": speech(["Evil Jester#2 says","You will never get","past me, ha! ha!"])
			elif city!="00": speech(["The Jester says:","This Game is FUN!"])
		"N":
			if city=="00" and current.world=="01":
				speech(["Booga says:","Before I turned","to stone I hid","it in the Dungeon","of This and That."] if int(current.quest3)==3 else ["Booga says:","Learn wise sayings","They are good!"])
			elif city=="08": shrine()
		"Z":
			if city=="08":
				say("The Young-One says")
				if int(current.quest3)<69:
					speech(["To get to the gate","you must remove","the mountains in","your way. Get the","Potion of Mountain","Removing from","Anthony Firesword"])
					current.quest3=3
				elif int(current.quest3)<99: speech(["Now use the Potion","on the mountian by","the Gate!"])
				elif int(current.quest4)<89: speech(["To use the gate","you must have the","Ring of Power that","is located in the","Evil Castle!"])
				else: speech(["I have not much","more to say!"])
			elif city=="10" and entry=="FB": speech(["The Peasant says:","Leave me alone or","I will call the","Guards over!"])
			elif city!="00": speech(["The Peasant says:","Welcome brave","hero!!!"])
		"P":
			if city=="03": speech(["Lancis of Lot says"]+(["You will need the","Magic Armor and","Weapons located in","the Dungeon of","Frozen Frost"] if int(current.quest7)<67 else ["Good luck!"]))
			elif city=="09" and entry=="FA": speech(["Excavior says"]+(["Did you know that","to open the Shrines","you need the Silver","Key which is in the","Dungeon of","Something!"] if int(current.quest2)<67 else ["Good luck!"]))
			elif city=="09" and entry=="FB": speech(["Excalibor says"]+(["Did you know that","to open the Gates","you need the Magic","Gem which is in the","Dungeon of No Echo!"] if int(current.quest2)<67 else ["Good luck!"]))
			elif city=="10" and entry=="FB": speech(["Kel Dranstack says"]+(["Did you know that","to kill Evil Jester","#2 you need the","Staff of Death in","the Dungeon of","Nalixama in the","Sea of Lava."] if int(current.quest2)<67 else ["What do you think I","am, a plethra of","information?"]))
			elif city=="10" and entry=="FC": speech(["Sir Fur says"]+(["Did you know that","you must use the","Staff o' Opening","to enter the","Other Evil","Castle in the","Sea of Lava."] if int(current.quest5)<99 else ["Have fun!"]))
			elif city=="07": speech(["Shamoo says"]+(["Did you know that","to kill Evil Jester","#1 you need the","Finger of Death","in the Dungeon of","the Ice Man."] if int(current.quest2)<67 else ["Good luck!"]))
		"Y":
			if city!="00": offer("heal",200,["I can heal you","for 200 Gold."])
		"O":
			if city=="06":
				if int(current.quest3)==3: speech(["Anthony says:","Get me my Urn","of Power from","Booga first!"])
				elif int(current.quest3)==67:
					speech(["Anthony says","Thanks for","getting my Urn","back, here is","the Potion you","wanted."])
					current.quest3=69
				else: speech(["Anthony says","Welcome!","Adventurer!"])
			elif city!="00" and entry.begins_with("F"):
				if city=="10" and entry=="FC": speech(["Polaris says:","Remember the","word:","     QWERTY"])
				else: offer("exp",500,["I can raise 200","Exp for 500 GP"])
		"U":
			if city=="03": speech(["King Stephen says:","This is a very","important Quest,","Don't waste time!"])
			elif city=="05": speech(["Lord Ardradd says:","It is time for","you to die!!!"])
		"W":
			if city in ["09","10"]:
				var kind:=str(SHOP_LOCATIONS.get("%s:%d:%d"%[city,p.x,p.y],""))
				if kind=="": speech(["Sorry, I","can't help you!"])
				else: open_shop(kind)

func shrine() -> void:
	speech(["I am Mr. Im" if current.get("entry_key","")=="FA" else "I am Mr. Om","Let me look","within yourself.","I see that..."])
	var thresholds: Array=[200,600,1100,1500,2300,3000,4000,5000,7000]
	for i in range(thresholds.size()):
		if int(current.level)<i+2 and int(current.exp)>thresholds[i]:
			current.level=int(current.level)+1
			current.max_hp=int(current.max_hp)+(100 if current.role=="Warrior" else 50)
			current.max_mp=int(current.max_mp)+(0 if current.role=="Warrior" else 10)
			current.hp=current.max_hp
			current.mp=current.max_mp
			if int(current.level)==10: current.quest2=99
	speech(["You are now:","Level "+str(int(current.level)),"You may go now."])

func shop_menu(state: String, lines: Array, options: Array) -> void:
	command="shop_"+state
	shop_lines=lines
	shop_options=options
	menu_selection=0
	queue_redraw()

func offer(kind: String, price: int, lines: Array) -> void:
	shop_kind=kind
	shop_price=price
	shop_menu("confirm",lines+["Do you want to?"],["              Yes","              No"])

func open_shop(kind: String) -> void:
	shop_kind=kind
	match kind:
		"armor","weapon": shop_root()
		"diner": offer(kind,25,["Welcome to another","Joe's Diner!!!","I can sell 1 food","for 25 GP."])
		"inn": offer(kind,100,["Welcome to another","Joe's Inn!!!","You can sleep here","for 100 GP."])
		"ship":
			var count:=int(current.inventory.get("num_ships",current.inventory.get("mode",0)))
			var cost:=int({20:700,30:1000,40:9999}.get(count,500))
			offer(kind,cost,["Welcome to","4B's Shippry a","ship costs "+str(cost)+" GP."])
		"pub": shop_menu("confirm",["Welcome to another","Joe's Pub!!!","Want to buy some","information?"],["Yes, I do!","No thanks!"])

func shop_root() -> void:
	var name:="Armor" if shop_kind=="armor" else "Weapons"
	shop_menu("root",["Welcome to another","of Joe's "+("Armory" if shop_kind=="armor" else "Weaponry")],["1 Buy "+name,"2 Sell "+name,"3 Leave Shop"])

func shop_catalog(selling: bool) -> void:
	var catalog:=ARMOR_CATALOG if shop_kind=="armor" else WEAPON_CATALOG
	var options: Array=[]
	for item in catalog:
		var cost:=str(item[3] if selling else item[2])+"gp"
		options.append("----------" if selling and int(current.inventory[item[1]])<=0 else str(item[0]).rpad(19-cost.length())+cost)
	options.append("No, not now." if selling else "Not Interested!")
	shop_menu("sell" if selling else "buy",["Sell what?" if selling else ("What Type?" if shop_kind=="armor" else "What kind?")],options)

func shop_select(index: int) -> void:
	var stage:=command
	if index<0 or index>=shop_options.size(): return
	match stage:
		"shop_root":
			if index==2: command=""
			else: shop_catalog(index==1)
		"shop_buy","shop_sell":
			var catalog:=ARMOR_CATALOG if shop_kind=="armor" else WEAPON_CATALOG
			if index<catalog.size():
				var item: Array=catalog[index]
				var key: String=item[1]
				if stage=="shop_buy" and int(current.gold)>=int(item[2]):
					current.gold=int(current.gold)-int(item[2])
					current.inventory[key]=int(current.inventory[key])+1
				elif stage=="shop_sell" and int(current.inventory[key])>0:
					current.gold=mini(999,int(current.gold)+int(item[3]))
					current.inventory[key]=int(current.inventory[key])-1
					var ready_field:="armor" if shop_kind=="armor" else "weapon1"
					if int(current.inventory[key])==0 and int(current[ready_field])==int(item[4]): current[ready_field]=26
			shop_root()
		"shop_confirm":
			command=""
			if index==0:
				if shop_kind=="pub": shop_menu("pub",["Info List"],PUB_TOPICS)
				else: transact_offer()
		"shop_pub":
			command=""
			if index==7: say("Exit List")
			elif int(current.gold)<10: say("Need 5 gold!") # source's message, despite actual 10GP rule
			else:
				current.gold=int(current.gold)-10
				speech(["Well last time","I heard any thing","about:",str(PUB_TOPICS[index])+" was"]+PUB_NEWS[index])
	queue_redraw()

func transact_offer() -> void:
	if int(current.gold)<shop_price:
		say("Need more money!")
		return
	current.gold=int(current.gold)-shop_price
	match shop_kind:
		"diner":
			current.food=mini(999,int(current.food)+1)
			say("Come again!!")
		"inn":
			say("Good Night!!!")
			var loc: Array={"09:FA":[13,18],"09:FB":[47,9],"10:FC":[27,61]}.get(str(current.city)+":"+str(current.get("entry_key","")),[])
			if not loc.is_empty(): set_hero_position(Vector2i(loc[0]-1,loc[1]-1))
			current.hp=mini(int(current.max_hp),int(current.hp)+int(round(float(current.max_hp)/2.0)))
			current.mp=mini(int(current.max_mp),int(current.mp)+int(round(float(current.max_mp)/2.0)))
		"heal":
			current.hp=current.max_hp
			current.mp=current.max_mp
			say("Presto!")
		"exp":
			current.exp=mini(9999,int(current.exp)+200)
			say("Blammo!")
		"ship":
			var n:=int(current.inventory.get("num_ships",current.inventory.get("mode",0)))+10
			if n>=50: n=10
			current.inventory.num_ships=n
			current.inventory.mode=n # old port's misnamed NumShips field, for save compatibility
			var suffix:="" if n==10 else str(int(n/10.0))
			var berth: Array={10:[3,50],20:[3,51],30:[3,52],40:[4,53]}.get(n,[])
			if not berth.is_empty():
				current.inventory["ship_x"+suffix]=berth[0]
				current.inventory["ship_y"+suffix]=berth[1]
			say("Come again!!")

func shop_key(key: int, typed: String) -> void:
	if key==KEY_ESCAPE:
		# Deliberate safe cancel; BASIC MenuBar can accept the highlighted choice on Escape.
		if command in ["shop_buy","shop_sell"]: shop_root()
		else: command=""
	elif key==KEY_UP: menu_selection=posmod(menu_selection-1,shop_options.size())
	elif key==KEY_DOWN: menu_selection=posmod(menu_selection+1,shop_options.size())
	elif key in [KEY_ENTER,KEY_KP_ENTER]: shop_select(menu_selection)
	elif command=="shop_confirm" and typed in ["Y","N"]: shop_select(0 if typed=="Y" else 1)
	elif typed.is_valid_int() and int(typed)>=1 and int(typed)<=shop_options.size(): shop_select(int(typed)-1)
	queue_redraw()

func draw_shop() -> void:
	var top:=24 if command=="shop_confirm" else (17 if command=="shop_root" else 16)
	for i in range(shop_lines.size()): dos_text(13+i,21,str(shop_lines[i]))
	for i in range(shop_options.size()):
		dos_text(top+i,22,str(shop_options[i]),Color("#aa0000") if menu_selection==i else Color.WHITE)

# Milestone 5: original FAKEINT records; indices are one-based in QuickBASIC.
const SPELLS := [" Light Heal"," Light Wound"," Great Heal"," Great Wound"," Great Tremor"," Great Blink"," Fire Ball"," Dungeon Exit"," Create Food"," Change Money"," Exit List"]
const SPELL_COSTS := [2,5,5,10,20,20,10,50,30,0,0]
var combat_table: Array = []
var monsters: Array[Dictionary] = []
var monster_turns := 0
var turn_enabled := true
var spawn_enabled := true
var attack_range := 1
var money_text := ""
var hit_flash := 0.0
var flash_offset := Vector2i.ZERO

func clear_monsters() -> void:
	monsters.clear()
	for i in range(10): monsters.append({})

func monster_record(index: int, position: Vector2i) -> Dictionary:
	var m: Dictionary=combat_table[index-1].duplicate(true)
	m.pos=position
	m.record=index
	return m

func find_monster(p: Vector2i) -> int:
	var q:=Vector2i(posmod(p.x,70),posmod(p.y,70))
	for i in range(monsters.size()):
		if not monsters[i].is_empty() and monsters[i].pos==q: return i
	return -1

func monster_overlay(p: Vector2i) -> int:
	if current.get("city","")!="00": return -1
	var i:=find_monster(p)
	if i>=0: return str(monsters[i].id).unicode_at(0)
	return -1

func combat_name(m: Dictionary) -> String:
	if int(m.record)==13: return "Ardradd"
	var idx:=str(m.id).unicode_at(0)-65
	return str(world_info.look[idx]).trim_prefix("a ").trim_suffix(".").capitalize()

func choose_weapon() -> Dictionary:
	var code:=int(current.weapon1)
	var index:=42 if int(current.mode)==2 else (40 if code==26 else code+15)
	return combat_table[clampi(index-1,0,combat_table.size()-1)]

func begin_attack() -> void:
	if current.city not in ["00","05"]:
		say("Not Here!")
		return
	if current.city=="05": ensure_boss()
	attack_range=int(choose_weapon().range)
	look_offset=Vector2i.ZERO
	command="attack"
	var weapon_name: String="Cannons" if int(current.mode)==2 else ("Hands" if int(current.weapon1)==26 else ITEM_NAMES[clampi(int(current.weapon1),0,27)])
	speech(["Attack with",weapon_name+":"])

func attack_blocked(offset: Vector2i) -> bool:
	# Check the same viewport path for D terrain. The old per-pixel slope
	# and XOR trajectory are not cycle-accurate in this port.
	var n:=maxi(absi(offset.x),absi(offset.y))*16
	if n==0: return false
	for i in range(1,n+1):
		var q:=Vector2i(roundi(float(offset.x)*i/n),roundi(float(offset.y)*i/n))
		if char(tile_display(hero+q))=="D": return true
	return false

func kill_monster(i: int, xp: bool, gold: bool, ship_reduced: bool=false) -> void:
	var m:=monsters[i]
	if xp:
		var earned:=int(m.exp)
		if ship_reduced and int(current.mode)==2: earned=int(earned/4.0)
		current.exp=mini(9999,int(current.exp)+earned)
	if gold and (not ship_reduced or int(current.mode)!=2): current.gold=mini(999,int(current.gold)+int(int(m.exp)/10.0))
	monsters[i]={}

func attack_resolve(offset: Vector2i, roll: float) -> bool:
	var i:=find_monster(hero+offset)
	if i<0 or maxi(absi(offset.x),absi(offset.y))>int(choose_weapon().range) or attack_blocked(offset):
		say("Miss!")
		return false
	if int(floor(roll*20.0+1.0+float(current.dex)/10.0))>=int(current.dex):
		say("Miss!")
		return false
	var m:=monsters[i]
	m.hp=int(m.hp)-int(choose_weapon().damage)-(25-int(current.str))
	say("Hit!!!")
	flash_offset=offset
	hit_flash=0.25
	if int(m.hp)<=0:
		var name:=combat_name(m)
		kill_monster(i,true,true,true)
		if current.city=="05" and int(m.record)==13:
			current.quest7=99
			speech(["Lord Ardradd is","Dead!!!","Press a key..."])
			command="boss_defeated"
		else: say(name+" is Dead!!")
	return true

func finish_attack(cancel: bool=false) -> void:
	command=""
	if cancel: say("NOT!!!")
	else: attack_resolve(look_offset,rng.randf())
	if command!="boss_defeated": advance_combat(true)

func ensure_boss() -> bool:
	if int(current.quest7)==99: return false
	if monsters[0].is_empty():
		monsters[0]=monster_record(13,Vector2i(34,10))
		return true
	return false

func advance_combat(standing: bool=false, previous: Vector2i=Vector2i(-1,-1)) -> void:
	if not turn_enabled or int(current.mode)==3 or command in ["dead","boss_defeated"] or current.city not in ["00","05"]: return
	# MapScroll Mdraw repeats standing terrain/collision behavior before updating enemies.
	if standing:
		var glyph:=char(tile_display(hero))
		var blocked:=BLOCKED if current.city=="00" else TOWN_BLOCKED
		if (int(current.mode)==2 and glyph!="A") or (int(current.mode)==1 and blocked.contains(glyph)): return
		if int(current.mode)==1: hazard(glyph)
		if command=="dead": return
	monster_turns+=1
	if current.city=="05":
		var fresh:=ensure_boss()
		var old_pos:=hero if previous.x<0 else previous
		if not fresh and int(current.quest7)!=99 and old_pos.y+1<16:
			if int(current.quest7)<69:
				current.hp=0
				speech(["'Good bye,","foolish mortal!',","says Lord Ardradd"])
			elif int(floor(rng.randf()*25+2))+5>int(current.dex):
				current.hp=maxi(0,int(current.hp)-int(monsters[0].damage)+10)
				say("Ardradd Hits!")
			else: say("Ardradd Misses!")
		check_combat_death()
		return
	for i in range(10):
		if monsters[i].is_empty():
			if spawn_enabled: try_spawn(i)
			continue
		var m:=monsters[i]
		var pos: Vector2i=m.pos
		var dist:=hero-pos
		var reach:=int(m.range)
		m.round=int(m.round)+1
		# Original expiry predicate is impossible (both sides at once); retain that behavior.
		var terrain:=char(tile_at(pos))
		if maxi(absi(dist.x),absi(dist.y))<=reach:
			if enemy_terrain_ok(terrain,reach):
				if enemy_attack(m): break
			continue
		var dest:=pos
		if dist.x==0: dest.y+=signi(dist.y)
		elif dist.y==0: dest.x+=signi(dist.x)
		else:
			var choice:=rng.randi_range(1,3)
			if choice==1: dest+=Vector2i(signi(dist.x),signi(dist.y))
			# Source repeats IF Misc5=2; second assignment overwrites first.
			elif choice==2: dest.y+=signi(dist.y)
		if dest==hero or dest==pos or find_monster(dest)>=0: continue
		if enemy_terrain_ok(char(tile_at(dest)),reach): m.pos=Vector2i(posmod(dest.x,70),posmod(dest.y,70))
	check_combat_death()
	queue_redraw()

func enemy_terrain_ok(g: String, reach: int) -> bool:
	return not ((reach<3 and g=="A") or (reach<2 and g=="D") or "NOPUVWXYZ".contains(g))

func try_spawn(i: int) -> void:
	var cap: int=[11,11,11,11,15,15,15,18,19,20][clampi(int(current.level)-1,0,9)]
	if rng.randi_range(1,cap)<=10: return
	# Original random search chooses rows/columns 5..65 and excludes both hero axes.
	for attempt in range(4000):
		var p:=Vector2i(rng.randi_range(4,64),rng.randi_range(4,64))
		var g:=char(tile_at(p))
		if p.x==hero.x or p.y==hero.y: continue
		if (current.world=="01" and g in ["B","C"]) or (current.world=="02" and g=="S"):
			var index:=rng.randi_range(1,6) if current.world=="01" else int([6,1][rng.randi_range(0,1)])
			monsters[i]=monster_record(index,p)
			monsters[i].round=1
			return

func enemy_attack(m: Dictionary) -> bool:
	var name:=combat_name(m)
	if rng.randi_range(1,25)>int(current.dex):
		if m.id=="V":
			current.gold=maxi(0,int(current.gold)-rng.randi_range(5,49))
			say(name+" Steals!")
		else:
			current.hp=maxi(0,int(current.hp)-int(m.damage)-(25-int(current.str)))
			say(name+" Hits!")
			hit_flash=0.25
			flash_offset=Vector2i.ZERO
			return true
	else: say(name+" Misses!")
	return false

func check_combat_death() -> void:
	if int(current.hp)<=0 and command!="dead":
		current.hp=0
		command="dead"
		speech(["You are dead!","Press a key..."])

func begin_spells() -> void:
	if current.role!="Wizard":
		say("No spells!")
		return
	command="spells"
	menu_selection=0
	queue_redraw()

func spells_key(key: int, typed: String) -> void:
	if command=="spell_money":
		if key==KEY_ESCAPE: finish_spell("Exit Spell List")
		elif key==KEY_BACKSPACE: money_text=money_text.left(maxi(0,money_text.length()-1))
		elif typed.is_valid_int() and money_text.length()<3: money_text+=typed
		elif key in [KEY_ENTER,KEY_KP_ENTER]:
			# Original caps number of conversions against gold (not gold/10) and MainStats clamps GP/MP.
			var count:=mini(int(int(money_text)/10.0),int(current.gold))
			current.mp=mini(int(current.max_mp),int(current.mp)+count)
			current.gold=maxi(0,int(current.gold)-10*count)
			finish_spell("Spell successful!")
		queue_redraw()
		return
	if key==KEY_ESCAPE: finish_spell("Exit Spell List")
	elif key==KEY_UP: menu_selection=posmod(menu_selection-1,SPELLS.size())
	elif key==KEY_DOWN: menu_selection=posmod(menu_selection+1,SPELLS.size())
	elif key in [KEY_ENTER,KEY_KP_ENTER]: cast_spell(menu_selection+1)
	elif typed.is_valid_int() and int(typed)>=1 and int(typed)<=9: cast_spell(int(typed))
	queue_redraw()

func spell_damage(choice: int) -> void:
	for i in range(monsters.size()):
		var m:=monsters[i]
		if m.is_empty(): continue
		var delta: Vector2i=m.pos-hero
		if choice in [5,7] and maxi(absi(delta.x),absi(delta.y))>4: continue
		var damage:=10
		if choice==4: damage=rng.randi_range(13,27)
		elif choice==5: damage=rng.randi_range(18,62)
		elif choice==7: damage=rng.randi_range(23,77)
		m.hp=int(m.hp)-damage
		if int(m.hp)<=0: kill_monster(i,choice in [5,7],choice==5)

func spell_effect(choice: int) -> String:
	if choice==11: return "Exit Spell List"
	var cost:=int(SPELL_COSTS[choice-1])
	if int(current.mp)<cost: return "Not Enough MP!"
	current.mp=int(current.mp)-cost
	hit_flash=0.35
	flash_offset=Vector2i.ZERO
	match choice:
		1: current.hp=mini(int(current.max_hp),int(current.hp)+rng.randi_range(5,24))
		2,4,7: spell_damage(choice)
		3:
			var count:=int(ceil(float(int(float(current.max_hp)/4.0))/10.0))
			current.hp=mini(int(current.max_hp),int(current.hp)+10*count)
		5:
			# Tremor has a pre-damage Mdraw and the common post-spell Mdraw.
			advance_combat(true)
			spell_damage(choice)
			if str(current.city).begins_with("L"):
				speech(["The walls of the","dungeon collase","upon you!"])
				current.hp=0
				check_combat_death()
		6:
			if current.city!="00": return "Spell Fails!"
			for i in range(5000):
				var p:=Vector2i(rng.randi_range(9,59),rng.randi_range(9,59))
				var g:=char(tile_at(p))
				if (int(current.mode)==2 and current.world=="01" and g=="A") or (int(current.mode)==1 and ((current.world=="01" and g in ["B","C"]) or (current.world=="02" and g=="S"))):
					set_hero_position(p)
					return "Spell successful!"
			return "Spell Fails!"
		8:
			current.hp=maxi(0,int(current.hp)-200)
			if current.city=="00": return "Spell Fails!"
			exit_town()
		9: current.food=mini(999,int(current.food)+1)
	return "Spell successful!"

func cast_spell(choice: int) -> void:
	if choice==10:
		command="spell_money"
		money_text=""
		return
	var result:=spell_effect(choice)
	finish_spell(result)

func finish_spell(result: String) -> void:
	if command!="dead": command=""
	advance_combat(true)
	say(result)
	check_combat_death()
	queue_redraw()

func draw_spells() -> void:
	if command=="spell_money":
		dos_text(22,21,"How Much Gold?")
		dos_text(25,22,money_text+"_")
	else:
		dos_text(13,21,"Spell List:")
		for i in range(SPELLS.size()):
			dos_text(15+i,22,SPELLS[i],Color("#aa0000") if menu_selection==i else Color.WHITE)

# Milestone 6: sailing and source-derived first-person dungeon DRAW masks.
var dungeon_draw: Array=[]
const DUNGEON_NAMES := {"01:46:6":"the Ice Man","01:27:3":"Frozen Frost","01:40:68":"the Ice Nixie","01:17:16":"No Echo","01:39:26":"Nothing","01:46:26":"Something","01:13:42":"This & That","02:41:40":"Nalixama","02:19:36":"Tempera"}
const CHESTS := {"L3:8:47":"quest7","L3:49:40":"quest2","L3:25:37":"quest6","L4:24:25":"quest1","L4:41:39":"quest3","L4:33:64":"quest4"}
const FACINGS := [Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT]
const FACING_NAMES := ["North","East","South","West"]

func ships_count() -> int:
	return int(current.inventory.get("num_ships",current.inventory.get("mode",0)))

func set_ships_count(n: int) -> void:
	current.inventory.num_ships=n
	current.inventory.mode=n # compatibility with milestone 2's field name

func ship_suffix(i: int) -> String:
	return "" if i==1 else str(i)

func ship_pos(i: int) -> Vector2i:
	var suffix:=ship_suffix(i)
	return Vector2i(int(current.inventory.get("ship_x"+suffix,0))-1,int(current.inventory.get("ship_y"+suffix,0))-1)

func set_ship_pos(i: int,p: Vector2i) -> void:
	var suffix:=ship_suffix(i)
	current.inventory["ship_x"+suffix]=p.x+1
	current.inventory["ship_y"+suffix]=p.y+1

func ship_overlay(p: Vector2i) -> bool:
	if current.get("city","")!="00" or current.world!="01": return false
	var gone:=ships_count()%10
	var q:=Vector2i(posmod(p.x,70),posmod(p.y,70))
	for i in range(1,5):
		if gone!=i and ship_pos(i)==q: return true
	return false

func board_or_disembark() -> bool:
	if int(current.mode)==2:
		var i:=ships_count()%10
		if i<1 or i>4: return false
		set_ship_pos(i,hero)
		set_ships_count(ships_count()-i)
		current.mode=1
		say("Exit ship!")
		return true
	for i in range(1,5):
		if ship_pos(i)==hero:
			current.mode=2
			set_ships_count(ships_count()+i)
			say("Enter ship!")
			return true
	return false

func sink_ship() -> void:
	if int(current.mode)!=2: return
	var i:=ships_count()%10
	if i>=1 and i<=4:
		for j in range(i,4): set_ship_pos(j,ship_pos(j+1))
		set_ship_pos(4,Vector2i(-1,-1))
		set_ships_count(maxi(0,ships_count()-10-i))
	current.mode=1

func facing() -> int:
	return posmod(int(current.get("facing",0)),4)

func dungeon_enter(name: String) -> bool:
	if name=="": return false
	current.x2=hero.x+1
	current.y2=hero.y+1
	current.city="L1"
	current.entry_key="DUNGEON"
	current.mode=3
	current.inventory.dungeon_level=1
	current.facing=0
	set_map("L1")
	speech(["Welcome to:","Dungeon of",name])
	return true

func dungeon_move(delta: Vector2i) -> bool:
	if delta in [Vector2i.LEFT,Vector2i.RIGHT]:
		current.facing=posmod(facing()+(1 if delta==Vector2i.RIGHT else -1),4)
		queue_redraw()
		return true
	var forward: Vector2i=FACINGS[facing()]
	var step:=forward if delta==Vector2i.UP else -forward
	var dest:=Vector2i(posmod(hero.x+step.x,70),posmod(hero.y+step.y,70))
	var glyph:=char(tile_display(dest))
	say(FACING_NAMES[facing()])
	if glyph=="D":
		say("Blocked!")
		return false
	if glyph=="P":
		say("Talk!")
		dungeon_bump()
		return false
	set_hero_position(dest)
	# Castle 05 has a first-person central floor, with ladders back to overhead mode.
	if current.city=="05": check_town_exit()
	return true

func dungeon_bump() -> void:
	if current.city!="L1": return
	if hero==Vector2i(20,21):
		say("Kelemore says")
		if int(current.quest1)<67: speech(["If you find me my","Sword I will give","you the Magic Gem."])
		elif int(current.quest1)<69:
			speech(["Thanks for finding","my Sword here is","the Magic Gem."])
			current.quest1=69
		else: say("Good Luck!")
	elif hero==Vector2i(40,37):
		say("James says")
		if int(current.quest6)<67: speech(["If you find me","some keys I will","give you the Staff","of Death to kill","Evil Jester #2"])
		elif int(current.quest6)<69:
			speech(["Thanks for getting","me some keys to","get out of my","shackles. Here is","the Staff like I","promised."])
			current.quest6=69
		else: say("Good Luck!")

func use_dungeon(glyph: String) -> bool:
	var k:="%s:%d:%d"%[current.city,hero.x+1,hero.y+1]
	if glyph=="T" and CHESTS.has(k):
		current[CHESTS[k]]=67
		say("You open the Chest")
		return true
	if current.city=="05" and hero in [Vector2i(34,39),Vector2i(34,32)] and glyph in ["E","F"]:
		var up:=hero.y==39
		current.mode=1
		set_hero_position(Vector2i(34,16 if up else 55))
		say("Climb up!" if up else "Climb down!")
		return true
	if not str(current.city).begins_with("L") or glyph not in ["E","F"]: return false
	var level:=int(current.inventory.dungeon_level)+(1 if glyph=="F" else -1)
	if level==0:
		exit_town()
		return true
	if level<1 or level>4: return false
	current.inventory.dungeon_level=level
	current.city="L"+str(level)
	set_map(current.city)
	say("Use ladder")
	return true

func dungeon_cells() -> Array:
	var f: Vector2i=FACINGS[facing()]
	var r:=Vector2i(-f.y,f.x)
	var tiles: Array=[]
	for depth in range(3):
		for side in range(-1,2):
			tiles.append(char(tile_display(hero+depth*f+side*r)))
	tiles.append(char(tile_display(hero+3*f)))
	return tiles

func dungeon_mask(i: int) -> void:
	for run in dungeon_draw[i]:
		var c:=int(run[3])
		draw_rect(Rect2(int(run[0]),int(run[1]),int(run[2]),1),COLOR_SEQUENCE[c])

func dungeon_wall_mask(base: int,left: bool,right: bool) -> void:
	var offset:=0 if left and right else (1 if not left and not right else (2 if left else 3))
	dungeon_mask(base+offset)

func dungeon_object(g: String,base: int) -> void:
	if g=="E": dungeon_mask(base)
	elif g=="F": dungeon_mask(base+1)
	elif g=="T": dungeon_mask(base+2)

func render_dungeon() -> void:
	draw_rect(Rect2(9,9,144,144),Color.BLACK)
	var t:=dungeon_cells()
	for depth in range(3):
		var j:=depth*3
		var base:=depth*11
		var left: bool=t[j]=="D"
		var right: bool=t[j+2]=="D"
		dungeon_mask(base+(0 if left else 1))
		dungeon_mask(base+(2 if right else 3))
		var front: bool=t[4+depth*3] == "D" if depth<2 else t[9]=="D"
		if front: dungeon_wall_mask(base+4,left,right)
		dungeon_object(str(t[j+1]),base+8)
		if front: break
		if depth==2: dungeon_mask(33)
	if command in ["look","talk","attack"]:
		# Original targeting still uses the overhead screen-grid bubble on the dungeon view.
		var pos:=Vector2(73+16*look_offset.x,73+16*look_offset.y)
		draw_rect(Rect2(pos,Vector2(16,16)),Color.WHITE,false,1)
	# Facing is added below the native raster, not drawn over original geometry.

# Milestone 7: UseIt2, source riddles, and the original conclusion.
const ENDING = preload("res://art/ending.png")
const END_WARRIOR := ["As you pry your","sword from the","body of Ardradd","you feel the","castle shake and","break apart. You","Take Ardradd's","sword and quikkly","leave his castle."]
const END_WIZARD := ["As you finish","casting your spell","Ardradd falls to","the floor dead.","You decide to","take his sword as","evidence. You","quikkly leave the","castle."]
const END_SHARED := [
	["As you run away","you glance back to","see the Other Evil","Castle sink slowly","into the lava.","","","",""],
	["You quikkly run to","the Castle of King","Stephen where you","are proclaimed a","Hero, you are then","rewarded 1000 GP &","are ask to attend","a great Celebration","in your name."]
]
var riddle_answer := ""
var ending_page := 0
var ending_role := "Wizard"

func use_options() -> Array:
	var result: Array=["------------------","------------------","------------------","------------------","------------------","------------------","------------------","Exit Menu"]
	match int(current.quest1):
		67: result[0]="Lion's Sword"
		69: result[0]="Magic Gem"
	if int(current.quest2)==67: result[1]="Silver Key"
	# The original placed the Urn label over Silver Key while still dispatching Silver Key.
	# Keep both visible, and make the Urn exchange-only, as TheNews requires.
	match int(current.quest3):
		67: result[2]="Urn of Power"
		69: result[2]="Mountain Remover"
	match int(current.quest4):
		67: result[3]="Finger o' Death"
		89: result[3]="Ring of Power"
	if int(current.quest5)==67: result[4]="Staff o' Opening"
	match int(current.quest6):
		67: result[5]="Lock Picking Key"
		69: result[5]="Staff o' Death"
	if int(current.quest7)==67: result[6]="Magic Stuff"
	return result

func begin_use_item() -> void:
	command="use_item"
	menu_selection=0
	queue_redraw()

func quest_reward(field: String,value: int,lines: Array) -> void:
	current[field]=value
	current.exp=mini(9999,int(current.exp)+100)
	hit_flash=0.35
	flash_offset=Vector2i.ZERO
	speech(lines)

func select_item(index: int) -> bool:
	command=""
	var glyph:=char(tile_display(hero))
	match index:
		0:
			if int(current.quest1)==69 and current.city=="00":
				quest_reward("quest1",99,["The Magic Gem","has now opened","the Gates of","Allasia!!!"])
				return true
		1:
			if int(current.quest2)==67 and current.city=="00" and glyph=="M":
				quest_reward("quest2",69,["The Silver","has now opened","the Shrines of","Allasia!!!"])
				return true
		2:
			if int(current.quest3)==69 and current.city=="00" and current.world=="01" and hero==Vector2i(38,3):
				quest_reward("quest3",99,["The Potion of","Mountian Removing","has make a path to","the secret Gate!"])
				return true
		3:
			if int(current.quest4)==67 and current.city=="04":
				quest_reward("quest4",69,["Evil Jester #1","is now dead!"])
				return true
			if int(current.quest4)==89 and current.city=="00":
				quest_reward("quest4",99,["You now wear the","Ring of Power!"])
				return true
		4:
			if int(current.quest5)==67 and current.world=="02" and current.city=="00" and hero==Vector2i(27,43):
				command="riddle"
				riddle_answer=""
				queue_redraw()
				return true
		5:
			if int(current.quest6)==69 and current.city=="05" and hero==Vector2i(34,58):
				quest_reward("quest6",99,["Evil Jester #2","is now dead!"])
				return true
		6:
			if int(current.quest7)==67:
				# Repair the BASIC typo "Worrior " so the Warrior gets his intended sword.
				current.weapon1=10 if current.role=="Warrior" else 9
				current.armor=15
				quest_reward("quest7",69,["You now wear the","Magic Stuff!"])
				return true
		7: queue_redraw(); return true
	say("Has no effect!")
	return false

func submit_riddle(value: String) -> bool:
	command=""
	if value.to_upper()!="THE END":
		say("ACCESS DENIED!!!")
		return false
	quest_reward("quest5",99,["The Other Evil","Castle is now","open for you to","enter!"])
	return true

func use_key(key: int,typed: String) -> void:
	if command=="riddle":
		if key==KEY_ESCAPE:
			command=""
			say("NOT!!!")
		elif key in [KEY_ENTER,KEY_KP_ENTER]: submit_riddle(riddle_answer)
		elif key==KEY_BACKSPACE: riddle_answer=riddle_answer.left(maxi(0,riddle_answer.length()-1))
		elif riddle_answer.length()<19 and typed.length()==1 and "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789 ".contains(typed): riddle_answer+=typed
	elif key==KEY_ESCAPE: command=""
	elif key==KEY_UP: menu_selection=posmod(menu_selection-1,8)
	elif key==KEY_DOWN: menu_selection=posmod(menu_selection+1,8)
	elif key in [KEY_ENTER,KEY_KP_ENTER]: select_item(menu_selection)
	elif typed.is_valid_int() and int(typed)>=1 and int(typed)<=8: select_item(int(typed)-1)
	queue_redraw()

func draw_use() -> void:
	if command=="riddle":
		var lines: Array=["A voice rings","out and says:","What is soon to","come but not yet","has???"]
		for i in range(lines.size()): dos_text(14+i,21,lines[i])
		dos_text(25,22,riddle_answer+"_")
	else:
		dos_text(13,21,"Use Item Menu")
		var list:=use_options()
		for i in range(list.size()): dos_text(16+i,22,list[i],Color("#aa0000") if menu_selection==i else Color.WHITE)

func begin_conclusion() -> void:
	ending_role=str(current.role)
	ending_page=0
	intro_elapsed=0.0
	command=""
	mode="conclusion"
	queue_redraw()

func conclusion_lines() -> Array:
	if ending_page==0: return END_WARRIOR if ending_role=="Warrior" else END_WIZARD
	if ending_page in [1,2]: return END_SHARED[ending_page-1]
	return []

func advance_conclusion() -> void:
	ending_page+=1
	intro_elapsed=0.0
	if ending_page>4: mode="menu"
	queue_redraw()

func draw_conclusion() -> void:
	if ending_page<=3:
		draw_texture(ENDING,Vector2.ZERO)
		var lines:=conclusion_lines()
		var ci:=clampi(int(intro_elapsed*30.0),0,15)
		for i in range(lines.size()):
			dos_text(8+i,12,str(lines[i]),COLOR_SEQUENCE[ci])
		footer("Conclusion", "Any key / click: continue")
	else:
		dos_text(8,5,"Be on the look out for:")
		dos_text(11,2,"Quikk Quest 2: Entrance DownUnder")
		footer("Thank you for playing!","Any key / click: main menu")

# Noninteractive route fixture: no monster RNG or forced quest flags. It uses
# walking, real gates/ladder transitions and the actual item/NPC handlers.
func test_boundary(p: Vector2i) -> bool:
	if current.city=="00" or int(current.mode)==3: return false
	var loc:=town_location(str(current.get("entry_key","")))
	return loc.size()==6 and (p.x==posmod(int(loc[0])-1,70) or p.x==posmod(int(loc[2])-1,70) or p.y==posmod(int(loc[1])-1,70) or p.y==posmod(int(loc[3])-1,70))

func test_jump(p: Vector2i) -> Vector2i:
	if current.city=="00" and int(current.quest1)==99 and int(current.mode)==1 and char(tile_display(p))=="H":
		for loc in world_info.locations:
			if loc.key not in ["H01","H02"]: continue
			var c: Array=loc.coords
			var a:=Vector2i(posmod(int(c[0])-1,70),posmod(int(c[1])-1,70))
			var b:=Vector2i(posmod(int(c[2])-1,70),posmod(int(c[3])-1,70))
			if p==a: return b
			if p==b: return a
	if current.city in ["03","04","06","07"] and char(tile_display(p)) in ["E","F"]:
		var ladders: Dictionary={"35:56":[35,33],"35:40":[35,17],"35:33":[35,56],"35:17":[35,40]} if current.city in ["03","04"] else {"19:10":[43,12],"43:10":[19,30],"19:28":[43,30],"43:28":[19,48],"19:46":[43,48],"43:12":[19,10],"19:30":[43,10],"43:30":[19,28],"19:48":[43,28],"43:48":[19,46]}
		var k:="%d:%d"%[p.x+1,p.y+1]
		if ladders.has(k):
			var c: Array=ladders[k]
			return Vector2i(c[0]-1,c[1]-1)
	return Vector2i(-1,-1)

func test_route(target: Vector2i, near: int=0, exiting: bool=false) -> bool:
	var start:=hero
	var seen: Dictionary={start:[]}
	var todo: Array[Vector2i]=[start]
	var last:=Vector2i(-1,-1)
	var idx:=0
	while idx<todo.size():
		var p:=todo[idx]; idx+=1
		if (exiting and test_boundary(p)) or (not exiting and maxi(absi(p.x-target.x),absi(p.y-target.y))<=near):
			last=p
			break
		var jump:=test_jump(p)
		if jump.x>=0 and not seen.has(jump) and not test_boundary(jump):
			seen[jump]=[p,Vector2i.ZERO];todo.append(jump)
		for d in FACINGS:
			var n:=Vector2i(posmod(p.x+d.x,70),posmod(p.y+d.y,70))
			if seen.has(n) or (test_boundary(n) and not exiting): continue
			var glyph:=char(tile_display(n))
			if int(current.mode)==2:
				if glyph!="A": continue
			elif int(current.mode)==3:
				if glyph in ["D","P"]: continue
			elif (BLOCKED if current.city=="00" else TOWN_BLOCKED).contains(glyph): continue
			seen[n]=[p,d];todo.append(n)
	if last.x<0:
		print("QUEST ROUTE UNREACHABLE ",current.world,"/",current.city," ",hero," -> ",target," near ",near," exiting ",exiting)
		return false
	var steps: Array=[]
	var p:=last
	while p!=start:
		var step: Array=seen[p]
		steps.push_front([p,step[1]])
		p=step[0]
	for step in steps:
		var d: Vector2i=step[1]
		if d==Vector2i.ZERO: use_terrain()
		else:
			if int(current.mode)==3: test_dungeon_face(d); d=Vector2i.UP
			if not move_hero(d):
				print("QUEST ROUTE BLOCKED ",current.city," ",hero," ",d)
				return false
		if exiting and current.city=="00": return true
		if hero!=step[0]:
			print("QUEST ROUTE DIVERGED ",current.city," ",hero," expected ",step[0])
			return false
	return not exiting

func test_talk(p: Vector2i) -> bool:
	if not test_route(p,4):return false
	begin_talk()
	look_offset=p-hero
	finish_talk()
	return true

func test_dungeon_face(d:Vector2i) -> void:
	while FACINGS[facing()]!=d: move_hero(Vector2i.RIGHT)

func test_dungeon_route(level:int,target:Vector2i) -> bool:
	var start:=Vector3i(hero.x,hero.y,int(current.inventory.dungeon_level))
	var end:=Vector3i(target.x,target.y,level)
	var seen: Dictionary={start:[]}
	var todo: Array[Vector3i]=[start]
	var index:=0
	while index<todo.size() and not seen.has(end):
		var p:=todo[index];index+=1
		var cells: PackedByteArray=maps["L"+str(p.z)]
		var g:=char(cells[p.y*70+p.x])
		var depth:=p.z+(1 if g=="F" else (-1 if g=="E" else 0))
		var adj: Array=[]
		if depth!=p.z and depth>=1 and depth<=4: adj.append([Vector3i(p.x,p.y,depth),Vector2i.ZERO])
		for d in FACINGS:
			var n:=Vector3i(posmod(p.x+d.x,70),posmod(p.y+d.y,70),p.z)
			if char(cells[n.y*70+n.x]) not in ["D","P"]: adj.append([n,d])
		for edge in adj:
			if seen.has(edge[0]): continue
			seen[edge[0]]=[p,edge[1]]
			todo.append(edge[0])
	if not seen.has(end):
		print("QUEST DUNGEON UNREACHABLE ",start," -> ",end)
		return false
	var steps: Array=[]
	var p:=end
	while p!=start:
		var edge: Array=seen[p]
		steps.push_front([p,edge[1]])
		p=edge[0]
	for edge in steps:
		var d: Vector2i=edge[1]
		if d==Vector2i.ZERO: use_terrain()
		else:
			test_dungeon_face(d)
			if not move_hero(Vector2i.UP): return false
		if Vector3i(hero.x,hero.y,int(current.inventory.dungeon_level))!=edge[0]: return false
	return true

func test_open_chest(entrance: Vector2i, level: int, chest: Vector2i) -> bool:
	if not test_route(entrance) or not enter_place(): return false
	if not test_dungeon_route(level,chest): return false
	use_terrain()
	if not test_dungeon_route(1,entrance): return false
	use_terrain()
	return current.city=="00"

func test_full_quest(role: String="Wizard") -> bool:
	# High HP/GP and ability fixtures avoid grinding and random monsters; every quest
	# flag is earned by original travel, chest, exchange or item actions, never assigned.
	start_game()
	turn_enabled=false
	spawn_enabled=false
	current.role=role
	current.max_hp=5000;current.hp=5000;current.gold=999;current.str=20;current.dex=20
	print("QUEST TRACE: No Echo and Magic Gem")
	if not test_route(Vector2i(16,15)) or not enter_place(): return false
	if not test_dungeon_route(4,Vector2i(23,24)): return false
	use_terrain()
	if int(current.quest1)!=67 or not test_dungeon_route(1,Vector2i(20,21)): return false
	test_dungeon_face(Vector2i.RIGHT)
	if move_hero(Vector2i.UP) or int(current.quest1)!=69: return false
	if not test_dungeon_route(1,Vector2i(16,15)): return false
	use_terrain(); use_terrain()
	if command!="use_item" or not select_item(0) or int(current.quest1)!=99: return false
	print("QUEST TRACE: Silver Key and shrine")
	if not test_open_chest(Vector2i(45,25),3,Vector2i(48,39)): return false
	if int(current.quest2)!=67 or not test_route(Vector2i(32,40) if role=="Wizard" else Vector2i(28,24)): return false
	use_terrain()
	if not select_item(1) or int(current.quest2)!=69: return false
	print("QUEST TRACE: Young-One, Urn, Anthony")
	if not test_route(Vector2i(35,11)) or not enter_place() or not test_talk(Vector2i(16,46)): return false
	if int(current.quest3)!=3 or not test_route(Vector2i.ZERO,0,true): return false
	if not test_open_chest(Vector2i(12,41),4,Vector2i(40,38)): return false
	if int(current.quest3)!=67 or not test_route(Vector2i(31,54)) or not enter_place(): return false
	if not test_talk(Vector2i(30,46)) or int(current.quest3)!=69: return false
	if not test_route(Vector2i.ZERO,0,true): return false
	if not test_route(Vector2i(38,3)): return false
	use_terrain()
	if not select_item(2) or int(current.quest3)!=99: return false
	print("QUEST TRACE: Finger, opening staff, magic equipment")
	if not test_open_chest(Vector2i(45,5),4,Vector2i(32,63)) or int(current.quest4)!=67: return false
	if not test_open_chest(Vector2i(26,2),3,Vector2i(7,46)) or int(current.quest7)!=67: return false
	use_terrain()
	if not select_item(6) or int(current.quest7)!=69 or int(current.weapon1)!=(9 if role=="Wizard" else 10): return false
	if not test_route(Vector2i(24,66)) or not enter_place(): return false
	if not test_route(Vector2i(50,55)): return false
	use_terrain()
	if int(current.quest5)!=67 or not test_route(Vector2i.ZERO,0,true): return false
	print("QUEST TRACE: ship purchase, Evil Castle")
	if not test_route(Vector2i(3,50)) or not enter_place(): return false
	if not test_talk(Vector2i(57,43)) or shop_kind!="ship" or command!="shop_confirm": return false
	shop_select(0)
	if ships_count()!=10 or not test_route(Vector2i.ZERO,0,true): return false
	if not test_route(Vector2i(2,49)) or not enter_place() or int(current.mode)!=2: return false
	if not test_route(Vector2i(62,56)) or not enter_place() or int(current.mode)!=1: return false
	if not test_route(Vector2i(62,54)) or not enter_place(): return false
	use_terrain()
	if not select_item(3) or int(current.quest4)!=69: return false
	if not test_route(Vector2i(25,61)): return false
	use_terrain()
	if int(current.quest4)!=89 or not test_route(Vector2i.ZERO,0,true): return false
	use_terrain()
	if not select_item(3) or int(current.quest4)!=99: return false
	if not test_route(Vector2i(62,56)) or not enter_place() or int(current.mode)!=2: return false
	if not test_route(Vector2i(2,49)) or not enter_place(): return false
	print("QUEST TRACE: Lava Sea and James")
	if not test_route(Vector2i(36,3)): return false
	use_terrain()
	if current.world!="02" or hero!=Vector2i(65,62): return false
	if not test_open_chest(Vector2i(18,35),3,Vector2i(24,36)) or int(current.quest6)!=67: return false
	if not test_route(Vector2i(40,39)) or not enter_place(): return false
	if not test_dungeon_route(1,Vector2i(40,37)): return false
	test_dungeon_face(Vector2i.UP)
	if move_hero(Vector2i.UP) or int(current.quest6)!=69: return false
	if not test_dungeon_route(1,Vector2i(40,39)): return false
	use_terrain()
	if not test_route(Vector2i(27,43)): return false
	if enter_place(): return false
	use_terrain()
	if not select_item(4) or command!="riddle": return false
	if submit_riddle("NO") or int(current.quest5)!=67: return false
	begin_use_item(); select_item(4)
	if not submit_riddle("THE END") or int(current.quest5)!=99: return false
	print("QUEST TRACE: Other Evil Castle, last confrontation")
	if not enter_place() or not test_route(Vector2i(34,58)): return false
	use_terrain()
	if not select_item(5) or int(current.quest6)!=99: return false
	if not test_route(Vector2i(34,55)): return false
	use_terrain()
	if int(current.mode)!=3: return false
	if not test_route(Vector2i(34,39)): return false
	use_terrain()
	if int(current.mode)!=1 or hero!=Vector2i(34,16): return false
	for i in range(5):
		if not move_hero(Vector2i.UP): return false
	begin_attack()
	if int(monsters[0].hp)!=700: return false
	for i in range(10):
		if int(current.quest7)==99: break
		if not attack_resolve(Vector2i.UP,0.1): return false
	if int(current.quest7)!=99 or command!="boss_defeated": return false
	begin_conclusion()
	if mode!="conclusion" or conclusion_lines()!=(END_WIZARD if role=="Wizard" else END_WARRIOR): return false
	for i in range(5): advance_conclusion()
	return mode=="menu"

func self_test() -> void:
	turn_enabled=false
	spawn_enabled=false
	assert(world.size()==4900 and tile_at(START)==66)
	assert([int(fixture.str),int(fixture.dex),int(fixture.int)]==[6,3,19])
	assert(int(fixture.hp)==50 and int(fixture.mp)==10 and int(fixture.gold)==80)
	assert(int(fixture.inventory.dagger)==1 and int(fixture.inventory.spell_book)==0 and int(fixture.weapon2)==4)
	saved_slot=fixture.duplicate(true)
	start_intro()
	for i in range(5):
		assert(intro_page==i and mode=="intro")
		advance_intro()
	assert(mode=="menu")
	start_make()
	for c in ["A","R","D","R","A","D","D"]: creation_key(0,c)
	creation_key(KEY_ENTER,"")
	creation_key(KEY_M,"M")
	creation_key(KEY_1,"1")
	creation_key(KEY_Y,"Y")
	assert(create_stage==4 and draft.name=="ARDRADD" and draft.role=="Wizard")
	assert(int(draft.hp)==50 and int(draft.mp)==10 and int(draft.gold)==80)
	for j in range(5):
		creation_key(KEY_Y,"Y")
		for ability in ["str","dex","int"]: assert(int(draft[ability])>=1 and int(draft[ability])<=20)
	creation_key(KEY_N,"N")
	assert(create_stage==5)
	creation_key(KEY_N,"N")
	assert(mode=="menu" and saved_slot.name==fixture.name)
	var warrior:=fresh_character("Warrior","TEST","F")
	assert(int(warrior.hp)==100 and int(warrior.mp)==0 and int(warrior.gold)==150 and int(warrior.food)==5)
	assert(int(warrior.inventory.short_sword)==1 and int(warrior.inventory.shield)==0 and int(warrior.weapon2)==3)
	var test_path := "user://milestone2-test-slot.json"
	assert(write_slot(warrior,test_path))
	var loaded:=read_slot(test_path)
	assert(loaded.name=="TEST" and loaded.role=="Warrior")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(test_path))
	start_game()
	assert(hero==START)
	assert(move_hero(Vector2i.LEFT) and hero==START+Vector2i.LEFT)
	assert(not move_hero(Vector2i.LEFT))
	start_game()
	_process(0.23)
	assert(phase==1)
	paused=true
	_process(0.5)
	assert(phase==1)
	assert(maps.size()==14)
	start_game()
	_process(1.01)
	assert(blink)
	assert(mouse_action(Vector2(80,20))=="up" and mouse_action(Vector2(80,140))=="down")
	assert(mouse_action(Vector2(20,80))=="left" and mouse_action(Vector2(140,80))=="right")
	assert(mouse_action(Vector2(80,80))=="pass" and mouse_action(Vector2(200,20))=="inventory" and mouse_action(Vector2(20,170))=="quit")
	start_opening()
	assert(credit_pages.size()==25 and mode=="opening")
	for i in range(27): advance_opening()
	assert(mode=="intro" and intro_page==0)
	print("ARDRADD M8 PASS: source title sequence, credits, palette blink and native mouse zones")
	start_game()
	assert(move_hero(Vector2i.RIGHT))
	assert(enter_place() and current.city=="03" and hero==Vector2i(34,66))
	assert(move_hero(Vector2i.DOWN) and current.city=="03")
	assert(move_hero(Vector2i.DOWN) and current.city=="00" and hero==Vector2i(34,33))
	begin_look()
	finish_look()
	assert(messages[-1]=="You see Yourself!")
	start_game()
	current.hp=10
	current.mp=2
	begin_camp()
	assert(command=="camp" and current.city=="10")
	finish_camp()
	assert(hero==START and int(current.hp)==26 and int(current.mp)==5 and int(current.food)==4)
	hazard("L")
	assert(int(current.hp)==21)
	current.hp=5
	hazard("S")
	assert(command=="dead" and int(current.hp)==0)
	restore_life()
	assert(current.city=="03" and hero==Vector2i(34,12) and int(current.hp)==1)
	assert(write_slot(current,test_path))
	loaded=read_slot(test_path)
	assert(loaded.city=="03" and loaded.entry_key=="E")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(test_path))
	start_game()
	set_hero_position(Vector2i(21,43))
	assert(enter_place() and current.city=="09" and hero==Vector2i(16,28))
	exit_town()
	assert(hero==Vector2i(21,43))
	start_game()
	set_hero_position(Vector2i(35,33))
	use_terrain()
	assert(hero==Vector2i(35,33))
	command="ready_root"; menu_selection=0
	ready_key(KEY_1,"1")
	assert(command=="ready_weapon")
	ready_key(KEY_2,"2")
	assert(int(current.weapon1)==2)
	print("ARDRADD M3 PASS: original 14 maps, Castle and Amber traversal, Look, camp, hazard, restoration, city save, locked gate, Ready")
	start_game()
	assert(move_hero(Vector2i.RIGHT) and enter_place())
	for i in range(11): assert(move_hero(Vector2i.UP))
	assert(hero==Vector2i(34,55))
	use_terrain()
	assert(hero==Vector2i(34,32))
	for i in range(7): assert(move_hero(Vector2i.DOWN))
	use_terrain()
	assert(hero==Vector2i(34,16))
	for i in range(2): assert(move_hero(Vector2i.UP))
	assert(hero==Vector2i(34,14))
	begin_talk(); look_offset=Vector2i(0,-4); finish_talk()
	assert(messages.has("King Stephen says:") and messages[-1]=="Don't waste time!" and hero==Vector2i(34,14))
	start_game()
	set_hero_position(Vector2i(21,43))
	assert(enter_place() and current.city=="09")
	talk_to("W",Vector2i(27,12))
	assert(command=="shop_confirm" and shop_kind=="diner")
	shop_select(1)
	assert(int(current.gold)==80 and int(current.food)==5)
	talk_to("W",Vector2i(27,12)); shop_select(0)
	assert(int(current.gold)==55 and int(current.food)==6)
	current.gold=24
	talk_to("W",Vector2i(27,12)); shop_select(0)
	assert(int(current.gold)==24 and int(current.food)==6)
	current.gold=80
	talk_to("W",Vector2i(20,5)); shop_select(0); shop_select(1)
	assert(int(current.gold)==55 and int(current.inventory.dagger)==2)
	current.weapon1=2
	shop_select(1); shop_select(1)
	assert(int(current.gold)==60 and int(current.inventory.dagger)==1 and int(current.weapon1)==2)
	shop_select(1); shop_select(1)
	assert(int(current.gold)==65 and int(current.inventory.dagger)==0 and int(current.weapon1)==26)
	shop_select(2)
	talk_to("W",Vector2i(60,4)); shop_select(0); shop_select(4)
	assert(int(current.gold)==55 and messages[-1]=="tains to get there!")
	talk_to("W",Vector2i(14,5)); shop_select(1); shop_select(0)
	assert(int(current.gold)==130 and int(current.inventory.cloth)==0)
	shop_select(0); shop_select(0)
	assert(int(current.gold)==30 and int(current.inventory.cloth)==1)
	shop_select(2)
	current.gold=200; current.hp=1; current.mp=0
	talk_to("W",Vector2i(8,12)); shop_select(0)
	assert(int(current.gold)==100 and int(current.hp)==26 and int(current.mp)==5 and hero==Vector2i(12,17))
	start_game()
	set_hero_position(Vector2i(35,11))
	assert(enter_place() and current.city=="08")
	talk_to("Z",Vector2i(0,0))
	assert(int(current.quest3)==3 and messages[-1]=="Anthony Firesword")
	current.city="06"; current.quest3=67
	talk_to("O",Vector2i(0,0))
	assert(int(current.quest3)==69)
	current.city="08"; current.exp=7001; current.level=1
	shrine()
	assert(int(current.level)==10 and int(current.quest2)==99 and int(current.max_hp)==500 and int(current.max_mp)==100)
	start_game()
	set_hero_position(Vector2i(3,50))
	assert(enter_place() and current.city=="09" and current.entry_key=="FD")
	exit_town()
	assert(hero==Vector2i(3,50))
	current.gold=700
	open_shop("ship"); shop_select(0)
	assert(int(current.gold)==200 and int(current.inventory.num_ships)==10 and tile_display(Vector2i(2,49))==73)
	assert(write_slot(current,test_path))
	loaded=read_slot(test_path)
	assert(int(loaded.inventory.num_ships)==10)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(test_path))
	print("ARDRADD M4 PASS: Castle stair route and King dialogue, Diner, Weaponry, Armory, Pub, Inn, quest states, shrine leveling, Narcon seam, ship purchase and save")
	# Source/byte checks, independent of turnful enemy retaliation.
	assert(combat_table.size()==42 and int(combat_table[16].damage)==15 and int(combat_table[16].range)==1)
	assert(combat_table[1].id==combat_table[7].id and int(combat_table[1].damage)!=int(combat_table[7].damage))
	start_game()
	current.str=20; current.dex=20; current.weapon1=2
	monsters[0]=monster_record(2,hero+Vector2i(1,1))
	assert(tile_display(hero+Vector2i(1,1))==86)
	assert(attack_resolve(Vector2i(1,1),0.1) and int(monsters[0].hp)==10)
	assert(attack_resolve(Vector2i(1,1),0.1) and monsters[0].is_empty())
	assert(int(current.exp)==70 and int(current.gold)==87)
	assert(not attack_resolve(Vector2i(2,0),0.1))
	start_game()
	monsters[0]=monster_record(2,hero+Vector2i(4,4)); monsters[0].hp=10
	monsters[1]=monster_record(2,hero+Vector2i(5,0)); monsters[1].hp=10
	assert(spell_effect(2)=="Spell successful!" and int(current.mp)==5)
	assert(monsters[0].is_empty() and monsters[1].is_empty() and int(current.exp)==0 and int(current.gold)==80)
	start_game()
	monsters[0]=monster_record(2,hero+Vector2i(4,4)); monsters[0].hp=10
	monsters[1]=monster_record(2,hero+Vector2i(5,0)); monsters[1].hp=10
	current.mp=9
	assert(spell_effect(7)=="Not Enough MP!" and int(current.mp)==9 and int(monsters[0].hp)==10)
	current.mp=10
	assert(spell_effect(7)=="Spell successful!" and int(current.mp)==0)
	assert(monsters[0].is_empty() and int(monsters[1].hp)==10 and int(current.exp)==70 and int(current.gold)==80)
	start_game()
	current.hp=1; current.mp=10
	assert(spell_effect(1)=="Spell successful!" and int(current.mp)==8 and int(current.hp)>=6 and int(current.hp)<=25)
	start_game()
	current.mp=5; current.hp=10
	assert(spell_effect(3)=="Spell successful!" and int(current.hp)==30 and int(current.mp)==0)
	start_game()
	turn_enabled=true
	var count:=monster_turns
	pass_turn()
	assert(monster_turns==count+1)
	var inv_key:=InputEventKey.new()
	inv_key.keycode=KEY_I; inv_key.pressed=true
	_unhandled_key_input(inv_key)
	assert(mode=="inventory" and monster_turns==count+1)
	_unhandled_key_input(inv_key)
	assert(mode=="game" and monster_turns==count+1)
	begin_attack()
	assert(monster_turns==count+1)
	finish_attack(true)
	assert(monster_turns==count+2)
	begin_spells(); cast_spell(11)
	assert(monster_turns==count+3)
	current.dex=0; current.hp=1
	monsters[0]=monster_record(3,hero+Vector2i(0,1))
	advance_combat()
	assert(command=="dead" and int(current.hp)==0)
	restore_life()
	assert(current.city=="03" and monsters[0].is_empty())
	turn_enabled=false
	start_game()
	current.mp=30; current.food=5
	assert(spell_effect(9)=="Spell successful!" and int(current.food)==6 and int(current.mp)==0)
	current.mp=0; current.max_mp=10; current.gold=80
	begin_spells(); cast_spell(10)
	spells_key(KEY_3,"3"); spells_key(KEY_0,"0"); spells_key(KEY_ENTER,"")
	assert(int(current.gold)==50 and int(current.mp)==3)
	current.mp=20
	assert(spell_effect(6)=="Spell successful!" and int(current.mp)==0 and char(tile_at(hero)) in ["B","C"])
	start_game()
	current.mp=20
	monsters[0]=monster_record(2,hero+Vector2i(4,4)); monsters[0].hp=10
	monsters[1]=monster_record(2,hero+Vector2i(5,0)); monsters[1].hp=10
	assert(spell_effect(5)=="Spell successful!" and monsters[0].is_empty() and int(monsters[1].hp)==10 and int(current.exp)==70 and int(current.gold)==87)
	start_game()
	current.mp=10
	monsters[0]=monster_record(2,hero+Vector2i(5,0)); monsters[0].hp=10
	assert(spell_effect(4)=="Spell successful!" and monsters[0].is_empty() and int(current.gold)==80 and int(current.exp)==0)
	start_game()
	current.world="02"; current.quest5=99
	set_map("02"); set_hero_position(Vector2i(27,43))
	assert(enter_place() and current.city=="05")
	assert(ensure_boss() and int(monsters[0].hp)==700)
	current.quest7=69; current.dex=20; current.str=20; current.weapon1=9
	set_hero_position(Vector2i(34,11)); monsters[0].hp=10
	assert(attack_resolve(Vector2i.UP,0.1) and command=="boss_defeated" and int(current.quest7)==99)
	print("ARDRADD M5 PASS: indexed FAKEINT records, dagger diagonal damage/reward, Light Wound vs Fire Ball, MP failure, heals, turn parity, retaliation and recovery")
	# M6: all nine dungeon entrances, first-person movement, ladder and chest state.
	turn_enabled=false
	for key in DUNGEON_NAMES:
		start_game()
		var parts: PackedStringArray=key.split(":")
		current.world=parts[0]
		set_map(current.world)
		set_hero_position(Vector2i(int(parts[1])-1,int(parts[2])-1))
		assert(enter_place() and current.city=="L1" and int(current.mode)==3)
		assert(char(tile_display(hero))=="E" and facing()==0 and dungeon_cells().size()==10)
		use_terrain()
		assert(current.city=="00" and int(current.mode)==1 and hero==Vector2i(int(parts[1])-1,int(parts[2])-1))
	start_game()
	set_hero_position(Vector2i(16,15)); assert(enter_place())
	var before:=hero
	assert(move_hero(Vector2i.RIGHT) and hero==before and facing()==1)
	assert(move_hero(Vector2i.LEFT) and facing()==0)
	current.quest1=67; set_hero_position(Vector2i(20,21)); current.facing=1
	assert(not move_hero(Vector2i.UP) and hero==Vector2i(20,21) and int(current.quest1)==69)
	current.quest6=67; set_hero_position(Vector2i(40,37)); current.facing=0
	assert(not move_hero(Vector2i.UP) and int(current.quest6)==69)
	set_hero_position(Vector2i(20,16)); assert(char(tile_display(hero))=="F")
	use_terrain(); assert(current.city=="L2" and int(current.inventory.dungeon_level)==2 and char(tile_display(hero))=="E")
	use_terrain(); assert(current.city=="L1")
	current.city="L3"; current.inventory.dungeon_level=3; set_map("L3")
	set_hero_position(Vector2i(48,39)); assert(char(tile_display(hero))=="T")
	use_terrain(); assert(int(current.quest2)==67 and char(tile_display(hero))=="Q")
	current.facing=3; current.hp=10; current.mp=2
	begin_camp(); finish_camp()
	assert(current.city=="L3" and int(current.mode)==3 and int(current.hp)==26 and int(current.food)==4)
	assert(write_slot(current,test_path))
	loaded=read_slot(test_path); assert(loaded.city=="L3" and int(loaded.mode)==3 and int(loaded.facing)==3)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(test_path))
	start_game()
	current.gold=700; open_shop("ship"); shop_select(0)
	set_hero_position(Vector2i(2,49))
	assert(enter_place() and int(current.mode)==2 and ships_count()==11 and char(tile_display(hero))=="A")
	assert(move_hero(Vector2i.LEFT) and hero==Vector2i(1,49))
	assert(int(choose_weapon().damage)==150 and int(choose_weapon().range)==3)
	assert(write_slot(current,test_path)); loaded=read_slot(test_path); assert(int(loaded.mode)==2)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(test_path))
	assert(enter_place() and int(current.mode)==1 and ships_count()==10 and ship_pos(1)==hero)
	assert(enter_place() and int(current.mode)==2)
	restore_life()
	assert(current.city=="03" and int(current.mode)==1 and ships_count()==0 and ship_pos(1)==Vector2i(-1,-1))
	start_game()
	current.gold=999
	open_shop("ship"); shop_select(0)
	current.gold=999; open_shop("ship"); shop_select(0)
	assert(ships_count()==20 and ship_pos(1)==Vector2i(2,49) and ship_pos(2)==Vector2i(2,50))
	set_hero_position(ship_pos(2)); assert(enter_place() and ships_count()==22)
	sink_ship()
	assert(ships_count()==10 and ship_pos(1)==Vector2i(2,49) and ship_pos(2)==Vector2i(-1,-1))
	set_hero_position(ship_pos(1)); assert(enter_place())
	assert(not move_hero(Vector2i.RIGHT) and hero==Vector2i(2,49))
	start_game()
	current.world="02"; current.quest5=99; set_map("02"); set_hero_position(Vector2i(27,43))
	assert(enter_place())
	set_hero_position(Vector2i(34,55)); use_terrain()
	assert(int(current.mode)==3 and hero==Vector2i(34,32))
	use_terrain(); assert(int(current.mode)==1 and hero==Vector2i(34,55))
	set_hero_position(Vector2i(34,16)); use_terrain()
	assert(int(current.mode)==3 and hero==Vector2i(34,39))
	use_terrain(); assert(int(current.mode)==1 and hero==Vector2i(34,16))
	print("ARDRADD M6 PASS: all dungeon entrances, compass, ladders, chest collection, two bump exchanges, dungeon camp/save, ship boarding/movement/cannons/disembarking/loss")
	# Exercise simultaneous inventory flags without the original shadowed Silver Key label.
	start_game()
	current.quest2=67; current.quest3=67
	assert(use_options()[1]=="Silver Key" and use_options()[2]=="Urn of Power")
	current.role="Warrior"; current.quest7=67
	assert(select_item(6) and int(current.weapon1)==10 and int(current.armor)==15)
	begin_conclusion(); assert(conclusion_lines()==END_WARRIOR)
	for i in range(5): advance_conclusion()
	assert(mode=="menu")
	assert(test_full_quest())
	assert(test_full_quest("Warrior"))
	print("ARDRADD M7 PASS: original complete quest route, items and riddle, both conclusion roles")
	get_tree().quit()
