extends Node
## Owns the domain state and exposes the original global names for legacy callers.

var config: GameConfig = GameConfig.new()
var level: LevelState = LevelState.new()
var editor: EditorState = EditorState.new()
var session: SessionState = SessionState.new()


var DSM_2: float:
	get: return session.challenge_mode_two
	set(value): session.challenge_mode_two = value
var __argument_relative: bool:
	get: return session.argument_relative
	set(value): session.argument_relative = value
var __objectDepths: Array:
	get: return session.object_depths
	set(value): session.object_depths = value
var __objectID2Depth: Array:
	get: return session.object_id_to_depth
	set(value): session.object_id_to_depth = value
var __objectNames: Array:
	get: return session.object_names
	set(value): session.object_names = value
var __part_emit: Array:
	get: return session.particle_emitters
	set(value): session.particle_emitters = value
var __part_syst: float:
	get: return session.particle_system
	set(value): session.particle_system = value
var __part_type: Array:
	get: return session.particle_types
	set(value): session.particle_types = value
var abajo: float:
	get: return config.key_down
	set(value): config.key_down = value
var apariencia: float:
	get: return level.game_style
	set(value): level.game_style = value
var arriba: float:
	get: return config.key_up
	set(value): config.key_up = value
var audiomaster: float:
	get: return config.master_volume
	set(value): config.master_volume = value
var author: String:
	get: return editor.author
	set(value): editor.author = value
var autoavance: float:
	get: return level.autoscroll_speed
	set(value): level.autoscroll_speed = value
var bg_level: Variant:
	get: return level.theme
	set(value): level.theme = str(value) if value is String or value is StringName else ""
var big_digits: int:
	get: return session.big_digits
	set(value): session.big_digits = value
var billbanzai: float:
	get: return editor.billbanzai
	set(value): editor.billbanzai = value
var bobomb: float:
	get: return editor.bobomb
	set(value): editor.bobomb = value
var bocina: float:
	get: return editor.bocina
	set(value): editor.bocina = value
var bombilla: float:
	get: return editor.bombilla
	set(value): editor.bombilla = value
var bonus_music: float:
	get: return level.bonus_music
	set(value): level.bonus_music = value
var bonus_obj: Variant:
	get: return level.bonus_trigger if is_instance_valid(level.bonus_trigger) else level.bonus_trigger_id
	set(value):
		level.bonus_trigger = value if value is GMObject else null
		level.bonus_trigger_id = int(value) if value is int or value is float else -1
var boospinning: float:
	get: return editor.boospinning
	set(value): editor.boospinning = value
var boss_music: float:
	get: return level.boss_music
	set(value): level.boss_music = value
var bowser: float:
	get: return editor.bowser
	set(value): editor.bowser = value
var bowser_obj: Variant:
	get: return level.boss_trigger if is_instance_valid(level.boss_trigger) else level.boss_trigger_id
	set(value):
		level.boss_trigger = value if value is GMObject else null
		level.boss_trigger_id = int(value) if value is int or value is float else -1
var brothers: float:
	get: return editor.brothers
	set(value): editor.brothers = value
var bulletbill_base: float:
	get: return editor.bulletbill_base
	set(value): editor.bulletbill_base = value
var buzzy: float:
	get: return editor.buzzy
	set(value): editor.buzzy = value
var cannon: float:
	get: return editor.cannon
	set(value): editor.cannon = value
var card: Array:
	get: return session.card
	set(value): session.card = value
var cardscore: float:
	get: return session.card_score
	set(value): session.card_score = value
var carrieditem: float:
	get: return session.carrieditem
	set(value): session.carrieditem = value
var carriedsprite: float:
	get: return session.carriedsprite
	set(value): session.carriedsprite = value
var carritedsprite: float:
	get: return session.carritedsprite
	set(value): session.carritedsprite = value
var checkpoint: float:
	get: return level.checkpoint
	set(value): level.checkpoint = value
var checkpoint_x: float:
	get: return level.checkpoint_x
	set(value): level.checkpoint_x = value
var checkpoint_y: float:
	get: return level.checkpoint_y
	set(value): level.checkpoint_y = value
var checkpointroom: int:
	get: return level.checkpoint_room
	set(value): level.checkpoint_room = value
var cheepcheep: float:
	get: return editor.cheepcheep
	set(value): editor.cheepcheep = value
var chomp: float:
	get: return editor.chomp
	set(value): editor.chomp = value
var cintas: float:
	get: return editor.cintas
	set(value): editor.cintas = value
var clear: float:
	get: return session.clear
	set(value): session.clear = value
var clown: float:
	get: return editor.clown
	set(value): editor.clown = value
var coin10: float:
	get: return session.coin10
	set(value): session.coin10 = value
var coins: float:
	get: return session.coins
	set(value): session.coins = value
var complete_CR: float:
	get: return editor.challenge_completed
	set(value): editor.challenge_completed = value
var completed_levels: float:
	get: return editor.completed_levels
	set(value): editor.completed_levels = value
var condiciones: float:
	get: return level.clear_condition_enabled
	set(value): level.clear_condition_enabled = value
var condiciones_clear: float:
	get: return level.clear_condition_met
	set(value): level.clear_condition_met = value
var condiciones_count: float:
	get: return level.clear_condition_count
	set(value): level.clear_condition_count = value
var condiciones_object: float:
	get: return level.clear_condition_object
	set(value): level.clear_condition_object = value
var condiciones_type: float:
	get: return level.clear_condition_type
	set(value): level.clear_condition_type = value
var controles_tactiles: float:
	get: return config.touch_controls
	set(value): config.touch_controls = value
var controller: float:
	get: return config.controller
	set(value): config.controller = value
var cooldown: float:
	get: return session.cooldown
	set(value): session.cooldown = value
var count_cull: float:
	get: return level.count_cull
	set(value): level.count_cull = value
var ctor: String:
	get: return session.ctor
	set(value): session.ctor = value
var cull_previous_x: float:
	get: return level.cull_previous_x
	set(value): level.cull_previous_x = value
var cull_previous_y: float:
	get: return level.cull_previous_y
	set(value): level.cull_previous_y = value
var cursor: float:
	get: return editor.cursor
	set(value): editor.cursor = value
var cursor_draw: float:
	get: return editor.cursor_draw
	set(value): editor.cursor_draw = value
var data: Array:
	get: return editor.data
	set(value): editor.data = value
var dead_type: float:
	get: return session.dead_type
	set(value): session.dead_type = value
var derecha: float:
	get: return config.key_right
	set(value): config.key_right = value
var desc: Variant:
	get: return editor.description
	set(value): editor.description = str(value) if value is String or value is StringName else ""
var descver: String:
	get: return editor.descver
	set(value): editor.descver = value
var died: float:
	get: return session.died
	set(value): session.died = value
var difficulty: float:
	get: return editor.difficulty
	set(value): editor.difficulty = value
var difficultyd: float:
	get: return editor.difficultyd
	set(value): editor.difficultyd = value
var directorio: String:
	get: return editor.levels_directory
	set(value): editor.levels_directory = value
var discord_initialized: bool:
	get: return session.discord_initialized
	set(value): session.discord_initialized = value
var door: float:
	get: return editor.door
	set(value): editor.door = value
var drez: String:
	get: return editor.drez
	set(value): editor.drez = value
var dsm: float:
	get: return session.challenge_mode
	set(value): session.challenge_mode = value
var dsm_entorno: Array:
	get: return level.dsm_entorno
	set(value): level.dsm_entorno = value
var editor_activity: float:
	get: return editor.editor_activity
	set(value): editor.editor_activity = value
var editor_lock: float:
	get: return editor.editor_lock
	set(value): editor.editor_lock = value
var ef_repeat: float:
	get: return level.ef_repeat
	set(value): level.ef_repeat = value
var effect_star: float:
	get: return config.star_effect
	set(value): config.star_effect = value
var entorno: String:
	get: return editor.entorno
	set(value): editor.entorno = value
var estalactita: float:
	get: return editor.estalactita
	set(value): editor.estalactita = value
var etiq_nm: String:
	get: return editor.etiq_nm
	set(value): editor.etiq_nm = value
var etiqueta1: float:
	get: return editor.tag_one
	set(value): editor.tag_one = value
var etiqueta1_temp: float:
	get: return editor.loaded_tag_one
	set(value): editor.loaded_tag_one = value
var etiqueta2: float:
	get: return editor.tag_two
	set(value): editor.tag_two = value
var etiqueta2_temp: float:
	get: return editor.loaded_tag_two
	set(value): editor.loaded_tag_two = value
var fade: float:
	get: return level.fade
	set(value): level.fade = value
var floruga: float:
	get: return editor.floruga
	set(value): editor.floruga = value
var flower: float:
	get: return editor.flower
	set(value): editor.flower = value
var font_google: int:
	get: return session.font_google
	set(value): session.font_google = value
var font_google_legacy: int:
	get: return session.font_google_legacy
	set(value): session.font_google_legacy = value
var foo: float:
	get: return session.foo
	set(value): session.foo = value
var fuegos: float:
	get: return editor.fuegos
	set(value): editor.fuegos = value
var gato: float:
	get: return editor.gato
	set(value): editor.gato = value
var gh: float:
	get: return session.gh
	set(value): session.gh = value
var goomba: float:
	get: return editor.goomba
	set(value): editor.goomba = value
var grrrol: float:
	get: return editor.grrrol
	set(value): editor.grrrol = value
var gw: float:
	get: return session.gw
	set(value): session.gw = value
var hammerbro: float:
	get: return editor.hammerbro
	set(value): editor.hammerbro = value
var hardness: String:
	get: return editor.hardness
	set(value): editor.hardness = value
var hd: float:
	get: return config.hd
	set(value): config.hd = value
var hen_mushroom: float:
	get: return session.hen_mushroom
	set(value): session.hen_mushroom = value
var hongo_e: float:
	get: return editor.hongo_e
	set(value): editor.hongo_e = value
var icecoin: float:
	get: return editor.icecoin
	set(value): editor.icecoin = value
var id_CR: float:
	get: return editor.challenge_id
	set(value): editor.challenge_id = value
var idioma: float:
	get: return config.language
	set(value): config.language = value
var init_DSM: float:
	get: return session.init_challenge_mode
	set(value): session.init_challenge_mode = value
var instance_deactivate: float:
	get: return level.instance_deactivate
	set(value): level.instance_deactivate = value
var intentos: String:
	get: return editor.intentos
	set(value): editor.intentos = value
var inventory: Array:
	get: return session.inventory
	set(value): session.inventory = value
var izquierda: float:
	get: return config.key_left
	set(value): config.key_left = value
var jugador: float:
	get:
		if session.has_active_player_override() or (PlayerRegistry.multi_player_mode and session.has_active_slot()):
			return session.active_player.character
		return config.character
	set(value):
		if session.has_active_player_override() or (PlayerRegistry.multi_player_mode and session.has_active_slot()):
			session.active_player.character = value
		else:
			config.character = value
var jump: float:
	get: return session.jump
	set(value): session.jump = value
var key_br: float:
	get: return session.key_br
	set(value): session.key_br = value
var key_h: String:
	get: return editor.key_h
	set(value): editor.key_h = value
var keymod: float:
	get: return session.keymod
	set(value): session.keymod = value
var keys: float:
	get: return session.keys
	set(value): session.keys = value
var koopa: float:
	get: return editor.koopa
	set(value): editor.koopa = value
var lanzar_agarrar: float:
	get: return config.key_run
	set(value): config.key_run = value
var last_level: String:
	get: return editor.last_level
	set(value): editor.last_level = value
var lava_lift: float:
	get: return editor.lava_lift
	set(value): editor.lava_lift = value
var level_g: float:
	get: return session.guardabot_level
	set(value): session.guardabot_level = value
var level_group: float:
	get: return editor.level_group
	set(value): editor.level_group = value
var level_id: String:
	get: return editor.level_id
	set(value): editor.level_id = value
var level_like: float:
	get: return editor.level_like
	set(value): editor.level_like = value
var level_name: String:
	get: return editor.level_name
	set(value): editor.level_name = value
var levelguardabot: String:
	get: return editor.guardabot_filename
	set(value): editor.guardabot_filename = value
var levelmusic: int:
	get: return level.level_music
	set(value): level.level_music = value
var liked_CR: float:
	get: return editor.challenge_liked
	set(value): editor.challenge_liked = value
var liveleves: float:
	get: return session.liveleves
	set(value): session.liveleves = value
var lives: float:
	get: return session.lives
	set(value): session.lives = value
var map_consult: float:
	get: return editor.map_consult
	set(value): editor.map_consult = value
var mariostart: float:
	get: return level.mariostart
	set(value): level.mariostart = value
var meteoritos: float:
	get: return level.meteorites
	set(value): level.meteorites = value
var minutos: float:
	get: return level.minutos
	set(value): level.minutos = value
var modo_noche: float:
	get: return level.night_mode
	set(value): level.night_mode = value
var modojuego: float:
	get: return session.modojuego
	set(value): session.modojuego = value
var mondi: float:
	get: return level.mondi
	set(value): level.mondi = value
var ms: float:
	get: return level.ms
	set(value): level.ms = value
var ms_check: float:
	get: return level.ms_check
	set(value): level.ms_check = value
var mushroom_platform: float:
	get: return editor.mushroom_platform
	set(value): editor.mushroom_platform = value
var music_effect: float:
	get: return level.music_effect
	set(value): level.music_effect = value
var my1: Variant:
	get: return config.legacy_profile_author()
	set(value): config.set_legacy_profile_author(value)
var my2: float:
	get: return config.my2
	set(value): config.my2 = value
var my3: float:
	get: return config.my3
	set(value): config.my3 = value
var my4: float:
	get: return config.my4
	set(value): config.my4 = value
var my5: float:
	get: return config.my5
	set(value): config.my5 = value
var my6: float:
	get: return config.my6
	set(value): config.my6 = value
var my7: float:
	get: return config.my7
	set(value): config.my7 = value
var n64: float:
	get: return session.n64
	set(value): session.n64 = value
var n64_music: float:
	get: return level.n64_music
	set(value): level.n64_music = value
var name_user: String:
	get: return config.name_user
	set(value): config.name_user = value
var name_users: String:
	get: return config.name_users
	set(value): config.name_users = value
var nm_play: float:
	get: return editor.guardabot_play_mode
	set(value): editor.guardabot_play_mode = value
var nota: float:
	get: return editor.nota
	set(value): editor.nota = value
var noteblock: float:
	get: return editor.noteblock
	set(value): editor.noteblock = value
var nrecord: float:
	get: return session.nrecord
	set(value): session.nrecord = value
var number_like: float:
	get: return editor.number_like
	set(value): editor.number_like = value
var numbers_lives: int:
	get: return session.numbers_lives
	set(value): session.numbers_lives = value
var onoff: float:
	get: return level.onoff
	set(value): level.onoff = value
var onoffblock: float:
	get: return level.onoffblock
	set(value): level.onoffblock = value
var pages_nm: float:
	get: return editor.pages_nm
	set(value): editor.pages_nm = value
var palaceblue: float:
	get: return session.palaceblue
	set(value): session.palaceblue = value
var palacegreen: float:
	get: return session.palacegreen
	set(value): session.palacegreen = value
var palacered: float:
	get: return session.palacered
	set(value): session.palacered = value
var palaceyellow: float:
	get: return session.palaceyellow
	set(value): session.palaceyellow = value
var pause: float:
	get: return config.key_pause
	set(value): config.key_pause = value
var pblock: float:
	get: return level.pblock
	set(value): level.pblock = value
var pink_coin10_x: float:
	get: return level.pink_coin10_x
	set(value): level.pink_coin10_x = value
var pink_coin10_y: float:
	get: return level.pink_coin10_y
	set(value): level.pink_coin10_y = value
var pink_coin1_x: float:
	get: return level.pink_coin1_x
	set(value): level.pink_coin1_x = value
var pink_coin1_y: float:
	get: return level.pink_coin1_y
	set(value): level.pink_coin1_y = value
var pink_coin2_x: float:
	get: return level.pink_coin2_x
	set(value): level.pink_coin2_x = value
var pink_coin2_y: float:
	get: return level.pink_coin2_y
	set(value): level.pink_coin2_y = value
var pink_coin3_x: float:
	get: return level.pink_coin3_x
	set(value): level.pink_coin3_x = value
var pink_coin3_y: float:
	get: return level.pink_coin3_y
	set(value): level.pink_coin3_y = value
var pink_coin4_x: float:
	get: return level.pink_coin4_x
	set(value): level.pink_coin4_x = value
var pink_coin4_y: float:
	get: return level.pink_coin4_y
	set(value): level.pink_coin4_y = value
var pink_coin5_x: float:
	get: return level.pink_coin5_x
	set(value): level.pink_coin5_x = value
var pink_coin5_y: float:
	get: return level.pink_coin5_y
	set(value): level.pink_coin5_y = value
var pink_coin6_x: float:
	get: return level.pink_coin6_x
	set(value): level.pink_coin6_x = value
var pink_coin6_y: float:
	get: return level.pink_coin6_y
	set(value): level.pink_coin6_y = value
var pink_coin7_x: float:
	get: return level.pink_coin7_x
	set(value): level.pink_coin7_x = value
var pink_coin7_y: float:
	get: return level.pink_coin7_y
	set(value): level.pink_coin7_y = value
var pink_coin8_x: float:
	get: return level.pink_coin8_x
	set(value): level.pink_coin8_x = value
var pink_coin8_y: float:
	get: return level.pink_coin8_y
	set(value): level.pink_coin8_y = value
var pink_coin9_x: float:
	get: return level.pink_coin9_x
	set(value): level.pink_coin9_x = value
var pink_coin9_y: float:
	get: return level.pink_coin9_y
	set(value): level.pink_coin9_y = value
var pink_coins: float:
	get: return level.pink_coins
	set(value): level.pink_coins = value
var pink_coins_draw: float:
	get: return level.pink_coins_draw
	set(value): level.pink_coins_draw = value
var pink_coins_total: float:
	get: return level.pink_coins_total
	set(value): level.pink_coins_total = value
var pinkcoins_count: float:
	get: return level.pinkcoins_count
	set(value): level.pinkcoins_count = value
var pipetype: float:
	get: return editor.pipetype
	set(value): editor.pipetype = value
var plant: float:
	get: return editor.plant
	set(value): editor.plant = value
var platform: float:
	get: return editor.platform
	set(value): editor.platform = value
var play: float:
	get: return session.play
	set(value): session.play = value
var play_lock: float:
	get: return session.play_lock
	set(value): session.play_lock = value
var played_levels: Array:
	get: return session.played_levels
	set(value): session.played_levels = value
var player_trail: float:
	get: return session.player_trail
	set(value): session.player_trail = value
var postchange: float:
	get: return session.postchange
	set(value): session.postchange = value
var postnivel: float:
	get: return session.post_level
	set(value): session.post_level = value
var postx: float:
	get: return session.postx
	set(value): session.postx = value
var posty: float:
	get: return session.posty
	set(value): session.posty = value
var powerup: float:
	get: return session.powerup
	set(value): session.powerup = value
var powerup_editor: float:
	get: return editor.powerup_editor
	set(value): editor.powerup_editor = value
var pp: float:
	get: return session.pp
	set(value): session.pp = value
var press_load: float:
	get: return editor.opened_from_editor
	set(value): editor.opened_from_editor = value
var pswitch: float:
	get: return level.pswitch
	set(value): level.pswitch = value
var record: float:
	get: return session.record
	set(value): session.record = value
var reserveitem: float:
	get: return session.reserveitem
	set(value): session.reserveitem = value
var resource_block: float:
	get: return editor.resource_block
	set(value): editor.resource_block = value
var resource_create: float:
	get: return editor.resource_create
	set(value): editor.resource_create = value
var resource_move: float:
	get: return editor.resource_move
	set(value): editor.resource_move = value
var risas: float:
	get: return editor.risas
	set(value): editor.risas = value
var saltar: float:
	get: return config.key_jump
	set(value): config.key_jump = value
var saltar_spin: float:
	get: return config.key_spin_jump
	set(value): config.key_spin_jump = value
var save_changes: Variant:
	get: return 0.0 if editor.save_filename.is_empty() else editor.save_filename
	set(value): editor.save_filename = str(value) if value is String or value is StringName else ""
var scroll_perc: float:
	get: return editor.scroll_perc
	set(value): editor.scroll_perc = value
var select_resource: int:
	get: return editor.selected_resource
	set(value): editor.selected_resource = value
var semisolid_platform: float:
	get: return editor.semisolid_platform
	set(value): editor.semisolid_platform = value
var serpentina: float:
	get: return editor.serpentina
	set(value): editor.serpentina = value
var shadows: float:
	get: return config.shadows
	set(value): config.shadows = value
var shallihold: float:
	get: return session.shallihold
	set(value): session.shallihold = value
var showfps: float:
	get: return config.show_fps
	set(value): config.show_fps = value
var size: float:
	get: return editor.size
	set(value): editor.size = value
var sm4j_style: float:
	get: return config.touch_layout
	set(value): config.touch_layout = value
var smb2mush: float:
	get: return editor.smb2mush
	set(value): editor.smb2mush = value
var sonidos: float:
	get: return editor.sound_selection
	set(value): editor.sound_selection = value
var soplete: float:
	get: return editor.soplete
	set(value): editor.soplete = value
var soplete_fire: float:
	get: return editor.soplete_fire
	set(value): editor.soplete_fire = value
var sounds_level: float:
	get: return level.sound_table
	set(value): level.sound_table = value
var spacekey: float:
	get: return session.spacekey
	set(value): session.spacekey = value
var spiketop: float:
	get: return editor.spiketop
	set(value): editor.spiketop = value
var spiny: float:
	get: return editor.spiny
	set(value): editor.spiny = value
var spring: float:
	get: return editor.spring
	set(value): editor.spring = value
var ss: float:
	get: return session.ss
	set(value): session.ss = value
var star: float:
	get: return session.star
	set(value): session.star = value
var star_flash: float:
	get: return session.star_flash
	set(value): session.star_flash = value
var starcoin: float:
	get: return editor.starcoin
	set(value): editor.starcoin = value
var style_course: float:
	get: return level.style_course
	set(value): level.style_course = value
var subpixels: bool:
	get: return config.subpixels
	set(value): config.subpixels = value
var tabvalue: float:
	get: return editor.tabvalue
	set(value): editor.tabvalue = value
var tag1_pub: String:
	get: return editor.tag1_pub
	set(value): editor.tag1_pub = value
var tag2_pub: String:
	get: return editor.tag2_pub
	set(value): editor.tag2_pub = value
var time_digits: int:
	get: return session.time_digits
	set(value): session.time_digits = value
var time_digits_white: int:
	get: return session.time_digits_white
	set(value): session.time_digits_white = value
var timer: float:
	get: return level.timer
	set(value): level.timer = value
var tuberia: float:
	get: return editor.tuberia
	set(value): editor.tuberia = value
var type_consult: float:
	get: return editor.type_consult
	set(value): editor.type_consult = value
var ubsi: float:
	get: return session.ubsi
	set(value): session.ubsi = value
var uhh: float:
	get: return session.uhh
	set(value): session.uhh = value
var user_gb: String:
	get: return editor.user_gb
	set(value): editor.user_gb = value
var ver: String:
	get: return session.ver
	set(value): session.ver = value
var verpub: float:
	get: return editor.verpub
	set(value): editor.verpub = value
var vsync: float:
	get: return config.vsync
	set(value): config.vsync = value
var w_scale: float:
	get: return config.window_scale
	set(value): config.window_scale = value
var warp_item: float:
	get: return session.warp_item
	set(value): session.warp_item = value
var warp_x: float:
	get: return session.warp_x
	set(value): session.warp_x = value
var warp_y: float:
	get: return session.warp_y
	set(value): session.warp_y = value
var water_speed: float:
	get: return level.water_speed
	set(value): level.water_speed = value
var wdigits: int:
	get: return session.wdigits
	set(value): session.wdigits = value
var wdigits_NSMBU: int:
	get: return session.nsmbu_digits_font
	set(value): session.nsmbu_digits_font = value
var wdigits_NSMBU_points: int:
	get: return session.nsmbu_points_font
	set(value): session.nsmbu_points_font = value
var wdigits_SMB: int:
	get: return session.smb_digits_font
	set(value): session.smb_digits_font = value
var wdigits_SMB2: int:
	get: return session.smb2_digits_font
	set(value): session.smb2_digits_font = value
var wdigits_SMB3: int:
	get: return session.smb3_digits_font
	set(value): session.smb3_digits_font = value
var world: float:
	get: return session.world
	set(value): session.world = value
var ycolor: float:
	get: return session.ycolor
	set(value): session.ycolor = value
var yoshi: float:
	get: return session.yoshi
	set(value): session.yoshi = value
var yoshi_egg: float:
	get: return editor.yoshi_egg
	set(value): editor.yoshi_egg = value
