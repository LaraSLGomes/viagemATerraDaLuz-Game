extends Node2D
## Mini-game / Side Quest: O Mistério das Luzes de Quixadá — Fuga dos OVNIs!
## O jogador percorre a trilha noturna dos monólitos fugindo dos feixes de luz dos OVNIs no céu,
## coleta 3 Fragmentos Estelares com [ E ] (entrando no InventoryManager) e alcança o Portal Seguro.

const CENA_MUSEU: String = "res://cenas/museu_fase.tscn"
const SOM_PORTAL: AudioStream = preload("res://audios/personagem/portal_quadro.ogg")
const SOM_COLETA: AudioStream = preload("res://audios/sounds/sfx_descoberta.mp3")
const SOM_VITORIA_QX: AudioStream = preload("res://audios/itens/puzzle_resolvido.ogg")
const FONTE_QX: FontFile = preload("res://assets/fonts/RevMiniPixel.ttf")
const TOTAL_FRAGMENTOS: int = 3
const MAX_ENERGIA: int = 3
const LIMITE_CAMERA_DIREITA: int = 3400

var _em_transicao: bool = false
var _fragmentos_coletados: int = 0
var _energia_atual: int = MAX_ENERGIA
var _invencivel_ate: float = 0.0
var _ultimo_checkpoint: Vector2 = Vector2(210, 468)
var _fragmento_proximo: Area2D = null
var _no_portal_final: bool = false
var _perto_comunicador: bool = false
var _cutscene_et_disparada: bool = false
var _comunicador_sintonizado: bool = false
var _minigame_radio_aberto: bool = false
var _tween_aviso: Tween
var _tween_obj: Tween

# Nós dos 3 Atos (ET + Comunicador + Sintonizador)
var _sprite_et: Sprite2D
var _layer_radio: CanvasLayer
var _painel_radio: Control
var _slots_radio: Dictionary = {}
var _cards_pecas: Dictionary = {}
var _pecas_encaixadas: Dictionary = {"cristal": false, "valvula": false, "fio": false}
var _arrastando_peca: String = ""
var _icone_arraste_qx: TextureRect
var _label_status_radio: Label
var _slider_freq: HSlider
var _osciloscopio: Control
var _barra_sintonia: ProgressBar
var _freq_alvo: float = 2.65
var _tempo_alinhado: float = 0.0
var _fase_onda: float = 0.0

@onready var player: CharacterBody2D = find_child("PlayerQuixada", true, false) as CharacterBody2D
@onready var options_menu: Control = find_child("options_menu", true, false) as Control
@onready var btn_config: Button = find_child("BotaoConfiguracoesHUD", true, false) as Button
@onready var label_nome_player: Label = find_child("LabelNomePlayer", true, false) as Label
@onready var label_fragmentos: Label = find_child("LabelFragmentos", true, false) as Label
@onready var label_energia: Label = find_child("LabelEnergia", true, false) as Label
@onready var label_objetivo: Label = find_child("LabelObjetivoAtual", true, false) as Label
@onready var card_objetivo: Control = find_child("CardObjetivoEntrada", true, false) as Control
@onready var label_aviso: Label = find_child("LabelAvisoQuixada", true, false) as Label
@onready var label_dica: Label = find_child("LabelDicaInteracao", true, false) as Label
@onready var fade_transicao: ColorRect = find_child("FadeTransicao", true, false) as ColorRect
@onready var area_portal: Area2D = find_child("AreaPortalQuixada", true, false) as Area2D
@onready var luz_portal: PointLight2D = find_child("LuzPortalQuixada", true, false) as PointLight2D
@onready var particulas_portal: CPUParticles2D = find_child("ParticulasPortalQuixada", true, false) as CPUParticles2D
@onready var placa_portal: Label = find_child("LabelPlacaPortal", true, false) as Label


func _ready() -> void:
	_garantir_inventory_manager()

	if is_instance_valid(btn_config):
		btn_config.pressed.connect(_abrir_configuracoes)
	if is_instance_valid(options_menu):
		options_menu.visible = false
		if not options_menu.exit_options_menu.is_connected(_fechar_configuracoes):
			options_menu.exit_options_menu.connect(_fechar_configuracoes)

	if is_instance_valid(label_dica):
		label_dica.visible = false
	if is_instance_valid(label_aviso):
		label_aviso.visible = false

	# Lê personagem do Global e instancia versão feminina se escolhido
	var sexo_escolhido: String = "masculino"
	var nome_heroi: String = "Bento"
	var g: Node = get_node_or_null("/root/Global")
	if is_instance_valid(g):
		sexo_escolhido = str(g.sexo)
		nome_heroi = str(g.nome_personagem)
		g.set("fase_atual", "sidequest_quixada")
		g.set("cena_atual_path", "res://cenas/sidequest_quixada.tscn")

	var player_existente: Node2D = find_child("PlayerQuixada", true, false) as Node2D
	if sexo_escolhido == "feminina":
		var pos_ini: Vector2 = player_existente.position if is_instance_valid(player_existente) else Vector2(210, 468)
		var cena_fem: PackedScene = load("res://cenas/Personagem_menina.tscn") as PackedScene
		if cena_fem:
			var pai: Node = player_existente.get_parent() if is_instance_valid(player_existente) else self
			if is_instance_valid(player_existente):
				player_existente.name = "PlayerQuixadaAntigo"
				player_existente.queue_free()
			var novo_p: Node2D = cena_fem.instantiate() as Node2D
			novo_p.name = "PlayerQuixada"
			novo_p.position = pos_ini
			pai.add_child(novo_p)
			player = novo_p.find_child("CharacterBody2D", true, false) as CharacterBody2D

	if not is_instance_valid(player):
		player = find_child("CharacterBody2D", true, false) as CharacterBody2D

	if is_instance_valid(player):
		var cam: Camera2D = player.find_child("Camera2D", true, false) as Camera2D
		if is_instance_valid(cam):
			cam.limit_left = 0
			cam.limit_right = LIMITE_CAMERA_DIREITA
			cam.limit_top = 0
			cam.limit_bottom = 768

	if is_instance_valid(label_nome_player):
		label_nome_player.text = "Viajante: %s" % nome_heroi

	# Conecta os OVNIs patrulheiros
	var container_ovnis: Node = find_child("OvnisPatrulha", true, false)
	if is_instance_valid(container_ovnis):
		for o in container_ovnis.get_children():
			if o.has_signal("jogador_capturado"):
				o.connect("jogador_capturado", _on_ovni_capturou_jogador)

	# Conecta os 3 Fragmentos Estelares coletáveis com E
	var container_frags: Node = find_child("FragmentosEstelares", true, false)
	if is_instance_valid(container_frags):
		for f in container_frags.get_children():
			if f is Area2D:
				var area_f: Area2D = f as Area2D
				area_f.body_entered.connect(func(body: Node2D) -> void: _on_frag_entered(area_f, body))
				area_f.body_exited.connect(func(body: Node2D) -> void: _on_frag_exited(area_f, body))

	if is_instance_valid(area_portal):
		area_portal.body_entered.connect(_on_portal_entered)
		area_portal.body_exited.connect(_on_portal_exited)

	_configurar_atos_et_quixada()
	_atualizar_hud()
	_atualizar_portal()
	_executar_fade_in()
	_exibir_banner_objetivo()


func _garantir_inventory_manager() -> Node:
	var inv: Node = get_node_or_null("/root/InventoryManager")
	if is_instance_valid(inv):
		return inv
	var script_inv: Script = load("res://scripts/InventoryManager.gd") as Script
	if script_inv != null:
		var novo: Node = script_inv.new()
		novo.name = "InventoryManager"
		get_tree().root.add_child(novo)
		return novo
	return null


func esta_pausada() -> bool:
	if _em_transicao or _minigame_radio_aberto:
		return true
	if is_instance_valid(options_menu) and options_menu.visible:
		return true
	var inv: Node = get_node_or_null("/root/InventoryManager")
	if is_instance_valid(inv) and inv.has_method("esta_aberta") and bool(inv.call("esta_aberta")):
		return true
	return false


func _eh_tecla_interagir(event: InputEvent) -> bool:
	if InputMap.has_action("interagir") and event.is_action_pressed("interagir"):
		return true
	if event is InputEventKey and event.is_pressed() and not event.is_echo():
		var k: InputEventKey = event as InputEventKey
		if k.keycode == KEY_E or k.physical_keycode == KEY_E:
			return true
	return false


func _unhandled_input(event: InputEvent) -> void:
	if _em_transicao or _minigame_radio_aberto:
		return

	if event.is_action_pressed("ui_cancel"):
		if is_instance_valid(options_menu):
			if options_menu.visible:
				_fechar_configuracoes()
			else:
				_abrir_configuracoes()
			get_viewport().set_input_as_handled()
		return

	if esta_pausada():
		return

	if _eh_tecla_interagir(event):
		if is_instance_valid(_fragmento_proximo):
			_coletar_fragmento(_fragmento_proximo)
			get_viewport().set_input_as_handled()
			return
		if _perto_comunicador:
			if _comunicador_sintonizado:
				_mostrar_aviso("Transmissão já sintonizada! Entre no Portal Seguro ao lado [ E ] para voltar ao Museu.", 3.6)
			elif _fragmentos_coletados >= TOTAL_FRAGMENTOS:
				_abrir_minigame_radio()
			else:
				_mostrar_aviso("Você precisa coletar as 3 peças na trilha (%d/3) antes de usar o Comunicador!" % _fragmentos_coletados, 3.8)
			get_viewport().set_input_as_handled()
			return
		if _no_portal_final:
			if _comunicador_sintonizado:
				_concluir_e_voltar_museu()
			else:
				_mostrar_aviso("Primeiro colete as 3 peças e sintonize o Comunicador na bancada [ E ]!", 3.8)
			get_viewport().set_input_as_handled()


func _on_frag_entered(area_f: Area2D, body: Node2D) -> void:
	if not area_f.visible:
		return
	if body == player or body.is_in_group("player") or body.name == "CharacterBody2D":
		_fragmento_proximo = area_f
		if is_instance_valid(label_dica):
			label_dica.text = "[ E ] Coletar %s" % str(area_f.get_meta("nome_item", "Fragmento Estelar"))
			label_dica.visible = true


func _on_frag_exited(area_f: Area2D, body: Node2D) -> void:
	if body == player or body.is_in_group("player") or body.name == "CharacterBody2D":
		if _fragmento_proximo == area_f:
			_fragmento_proximo = null
			if is_instance_valid(label_dica) and not _no_portal_final:
				label_dica.visible = false


func _coletar_fragmento(area_f: Area2D) -> void:
	var nome_item: String = str(area_f.get_meta("nome_item", "Fragmento Estelar de Quixadá"))
	var id_item: String = str(area_f.get_meta("id_item", "quixada_frag"))
	area_f.visible = false
	area_f.monitoring = false
	_fragmento_proximo = null
	_ultimo_checkpoint = Vector2(area_f.global_position.x, 468.0)

	if is_instance_valid(label_dica):
		label_dica.visible = false

	_fragmentos_coletados = mini(TOTAL_FRAGMENTOS, _fragmentos_coletados + 1)

	var inv: Node = _garantir_inventory_manager()
	if is_instance_valid(inv) and inv.has_method("adicionar_item"):
		inv.call(
			"adicionar_item",
			id_item,
			nome_item,
			"Fragmento luminoso recolhido sob os monólitos de Quixadá durante a fuga dos OVNIs.",
			"Lenda • Quixadá",
			"res://assets/sidequest_quixada/cristal_luz_quixada.png",
			1
		)

	var sfx: AudioStreamPlayer = AudioStreamPlayer.new()
	sfx.stream = SOM_COLETA
	sfx.bus = &"efeitos"
	add_child(sfx)
	sfx.play()
	sfx.finished.connect(sfx.queue_free)

	_atualizar_hud()
	_atualizar_portal()

	if _fragmentos_coletados >= TOTAL_FRAGMENTOS:
		_mostrar_aviso("★ Todos os 3 Fragmentos Estelares coletados! Corra até o Portal Seguro no fim da trilha e aperte [ E ]!", 5.0)
	else:
		_mostrar_aviso("+1 %s (%d/%d) — cuidado com o feixe dos OVNIs!" % [nome_item, _fragmentos_coletados, TOTAL_FRAGMENTOS], 3.5)


func _on_ovni_capturou_jogador(_ovni: OvniPatrulha) -> void:
	var agora: float = float(Time.get_ticks_msec()) / 1000.0
	if _em_transicao or esta_pausada() or agora < _invencivel_ate:
		return
	_invencivel_ate = agora + 1.8
	_energia_atual -= 1
	_atualizar_hud()

	if is_instance_valid(player):
		player.set("bloqueado", true)
		var tw: Tween = create_tween()
		tw.tween_property(player, "modulate", Color(0.4, 1.0, 0.85, 1.0), 0.14)
		tw.parallel().tween_property(player, "global_position:y", player.global_position.y - 45.0, 0.25)
		tw.tween_property(player, "modulate", Color.WHITE, 0.18)
		tw.tween_callback(func() -> void:
			if _energia_atual <= 0:
				_energia_atual = MAX_ENERGIA
				_ultimo_checkpoint = Vector2(210, 468)
				player.global_position = _ultimo_checkpoint
				_atualizar_hud()
				_mostrar_aviso("O feixe do OVNI quase te abduziu! Você escapou de volta ao início da trilha — tente desviar quando a luz ficar amarela!", 4.5)
			else:
				player.global_position = _ultimo_checkpoint
				_mostrar_aviso("Quase abduzido! O feixe de luz te atingiu! (%d/%d escudos restantes)" % [_energia_atual, MAX_ENERGIA], 3.2)
			player.set("bloqueado", false)
		)


func _on_portal_entered(body: Node2D) -> void:
	if body == player or body.is_in_group("player") or body.name == "CharacterBody2D":
		_no_portal_final = true
		_atualizar_portal()
		if is_instance_valid(label_dica):
			label_dica.text = "[ E ] Escapar dos OVNIs e Retornar ao Museu" if _fragmentos_coletados >= TOTAL_FRAGMENTOS else "Colete os 3 Fragmentos Estelares (%d/3) para ativar o abrigo!" % _fragmentos_coletados
			label_dica.visible = true


func _on_portal_exited(body: Node2D) -> void:
	if body == player or body.is_in_group("player") or body.name == "CharacterBody2D":
		_no_portal_final = false
		if is_instance_valid(label_dica) and not is_instance_valid(_fragmento_proximo):
			label_dica.visible = false


func _atualizar_hud() -> void:
	if is_instance_valid(label_fragmentos):
		label_fragmentos.text = "Fragmentos Estelares: %d/%d" % [_fragmentos_coletados, TOTAL_FRAGMENTOS]
	if is_instance_valid(label_energia):
		label_energia.text = "Escudos contra OVNIs: %d/%d" % [_energia_atual, MAX_ENERGIA]
	if is_instance_valid(label_objetivo):
		if _fragmentos_coletados >= TOTAL_FRAGMENTOS:
			label_objetivo.text = "Objetivo: Corra ao Portal Seguro no fim da trilha [ E ]!"
			label_objetivo.add_theme_color_override("font_color", Color(0.55, 1.0, 0.78, 1.0))
		else:
			label_objetivo.text = "Objetivo: Fuja dos feixes dos OVNIs e colete %d/3 fragmentos com [ E ]" % _fragmentos_coletados


func _atualizar_portal() -> void:
	var liberado: bool = _fragmentos_coletados >= TOTAL_FRAGMENTOS
	if is_instance_valid(particulas_portal):
		particulas_portal.emitting = liberado
	if is_instance_valid(luz_portal):
		luz_portal.energy = 1.9 if liberado else 0.5
		luz_portal.color = Color(0.55, 1.0, 0.85, 1.0) if liberado else Color(0.55, 0.65, 0.82, 1.0)
	if is_instance_valid(placa_portal):
		placa_portal.text = "ABRIGO LIBERADO • [ E ]" if liberado else "ABRIGO (%d/%d)" % [_fragmentos_coletados, TOTAL_FRAGMENTOS]


func _concluir_e_voltar_museu() -> void:
	if _em_transicao:
		return
	_em_transicao = true
	if is_instance_valid(player):
		player.set("bloqueado", true)

	var g: Node = get_node_or_null("/root/Global")
	if is_instance_valid(g):
		g.set("quadro_retorno_id", "quixada_luzes")
		g.set("intro_museu_concluida", true)
		var lista_typed: Array[String] = []
		var atual: Variant = g.get("fases_concluidas")
		if atual is Array:
			for f in atual:
				var fs: String = str(f)
				if not lista_typed.has(fs):
					lista_typed.append(fs)
		if not lista_typed.has("sidequest_quixada"):
			lista_typed.append("sidequest_quixada")
		g.set("fases_concluidas", lista_typed)

	var inv: Node = _garantir_inventory_manager()
	if is_instance_valid(inv) and inv.has_method("sincronizar_fases_concluidas_no_diario"):
		inv.call("sincronizar_fases_concluidas_no_diario")

	var sfx: AudioStreamPlayer = AudioStreamPlayer.new()
	sfx.stream = SOM_PORTAL
	sfx.bus = &"efeitos"
	add_child(sfx)
	sfx.play()

	var tw: Tween = create_tween()
	if is_instance_valid(fade_transicao):
		fade_transicao.visible = true
		fade_transicao.modulate.a = 0.0
		tw.tween_property(fade_transicao, "modulate:a", 1.0, 0.6)
	tw.tween_callback(func() -> void:
		get_tree().change_scene_to_file(CENA_MUSEU)
	)


func _executar_fade_in() -> void:
	if not is_instance_valid(fade_transicao):
		return
	fade_transicao.visible = true
	fade_transicao.modulate.a = 1.0
	var tw: Tween = create_tween()
	tw.tween_property(fade_transicao, "modulate:a", 0.0, 0.5)
	tw.tween_callback(func() -> void:
		if is_instance_valid(fade_transicao):
			fade_transicao.visible = false
	)


func _exibir_banner_objetivo() -> void:
	if not is_instance_valid(card_objetivo):
		return
	if is_instance_valid(_tween_obj):
		_tween_obj.kill()
	card_objetivo.visible = true
	card_objetivo.modulate.a = 0.0
	_tween_obj = create_tween()
	_tween_obj.tween_interval(0.3)
	_tween_obj.tween_property(card_objetivo, "modulate:a", 1.0, 0.3)
	_tween_obj.tween_interval(5.2)
	_tween_obj.tween_property(card_objetivo, "modulate:a", 0.0, 0.4)
	_tween_obj.tween_callback(func() -> void:
		if is_instance_valid(card_objetivo):
			card_objetivo.visible = false
	)


func _mostrar_aviso(msg: String, duracao: float = 3.6) -> void:
	if not is_instance_valid(label_aviso):
		return
	if is_instance_valid(card_objetivo) and card_objetivo.visible:
		card_objetivo.visible = false
	if is_instance_valid(_tween_aviso):
		_tween_aviso.kill()
	label_aviso.text = msg
	label_aviso.visible = true
	label_aviso.modulate.a = 0.0
	_tween_aviso = create_tween()
	_tween_aviso.tween_property(label_aviso, "modulate:a", 1.0, 0.2)
	_tween_aviso.tween_interval(duracao)
	_tween_aviso.tween_property(label_aviso, "modulate:a", 0.0, 0.35)
	_tween_aviso.tween_callback(func() -> void:
		if is_instance_valid(label_aviso):
			label_aviso.visible = false
	)


func _abrir_configuracoes() -> void:
	if is_instance_valid(options_menu):
		options_menu.visible = true
		if is_instance_valid(player):
			player.set("bloqueado", true)


func _fechar_configuracoes() -> void:
	if is_instance_valid(options_menu):
		options_menu.visible = false
		if is_instance_valid(player) and not _minigame_radio_aberto:
			player.set("bloqueado", false)


# ==============================================================================
# REESTRUTURAÇÃO EM 3 ATOS: ET NA PEDRA, COLETA DE PEÇAS E SINTONIZADOR CÓSMICO
# ==============================================================================

func _configurar_atos_et_quixada() -> void:
	var base_qx: String = "res://assets/sidequest_quixada/novos/"

	# --- ATO 1: Cristais ao redor da pedra inicial + ET observando os cristais ---
	var tex_cristal: Texture2D = load(base_qx + "peca_cristal.png") as Texture2D
	if tex_cristal != null:
		for pos_c: Vector2 in [Vector2(475, 535), Vector2(510, 542), Vector2(540, 530)]:
			var cr := Sprite2D.new()
			cr.texture = tex_cristal
			cr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			cr.scale = Vector2(0.55, 0.55)
			cr.position = pos_c
			cr.z_index = 0
			add_child(cr)

	_sprite_et = Sprite2D.new()
	_sprite_et.name = "ETDescoberta"
	_sprite_et.texture = load(base_qx + "et_coletando.png") as Texture2D
	_sprite_et.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite_et.scale = Vector2(1.45, 1.45)
	_sprite_et.position = Vector2(430, 515)
	_sprite_et.z_index = 1
	add_child(_sprite_et)

	var area_et := Area2D.new()
	area_et.name = "AreaGatilhoET"
	area_et.position = Vector2(430, 515)
	var col_et := CollisionShape2D.new()
	var rect_et := RectangleShape2D.new()
	rect_et.size = Vector2(210, 180)
	col_et.shape = rect_et
	area_et.add_child(col_et)
	add_child(area_et)
	area_et.body_entered.connect(_on_aproximou_do_et)

	# --- ATO 2: Atualizar os 3 coletáveis para Cristal Brilhante, Válvula de Rádio e Fio de Cobre ---
	var pecas_info: Array[Dictionary] = [
		{"id": "peca_cristal", "nome": "Cristal Brilhante", "tex": base_qx + "peca_cristal.png"},
		{"id": "peca_valvula", "nome": "Válvula de Rádio", "tex": base_qx + "peca_valvula.png"},
		{"id": "peca_fio", "nome": "Fio de Cobre", "tex": base_qx + "peca_fio.png"},
	]
	var container_frags: Node = find_child("FragmentosEstelares", true, false)
	if is_instance_valid(container_frags):
		var idx: int = 0
		for f: Node in container_frags.get_children():
			if f is Area2D and idx < pecas_info.size():
				var info: Dictionary = pecas_info[idx]
				f.set_meta("id_item", info["id"])
				f.set_meta("nome_item", info["nome"])
				var sp_f: Sprite2D = f.find_child("Sprite2D", true, false) as Sprite2D
				if is_instance_valid(sp_f):
					var tex_p: Texture2D = load(String(info["tex"])) as Texture2D
					if tex_p != null:
						sp_f.texture = tex_p
				idx += 1

	# Atualizar visual dos OVNIs para o novo sprite da nave
	var container_ovnis: Node = find_child("OvnisPatrulha", true, false)
	var tex_nave: Texture2D = load(base_qx + "nave_ovni_nova.png") as Texture2D
	if is_instance_valid(container_ovnis) and tex_nave != null:
		for o: Node in container_ovnis.get_children():
			var sp_o: Sprite2D = o.find_child("Sprite2D", true, false) as Sprite2D
			if is_instance_valid(sp_o):
				sp_o.texture = tex_nave

	# --- Bancada / Rádio Antigo apoiado no chão e atrás do personagem ([ E ] Usar Comunicador) ---
	var bancada := Sprite2D.new()
	bancada.name = "BancadaComunicador"
	bancada.texture = load(base_qx + "comunicador_bancada.png") as Texture2D
	bancada.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	bancada.position = Vector2(2920, 540)
	bancada.z_index = -1
	add_child(bancada)

	var area_com := Area2D.new()
	area_com.name = "AreaComunicador"
	area_com.position = Vector2(2920, 540)
	var col_com := CollisionShape2D.new()
	var rect_com := RectangleShape2D.new()
	rect_com.size = Vector2(140, 140)
	col_com.shape = rect_com
	area_com.add_child(col_com)
	add_child(area_com)
	area_com.body_entered.connect(func(body: Node2D) -> void:
		if body == player or body.is_in_group("player") or body.name == "CharacterBody2D":
			_perto_comunicador = true
			if is_instance_valid(label_dica):
				label_dica.text = "[ E ] Usar Comunicador"
				label_dica.visible = true
	)
	area_com.body_exited.connect(func(body: Node2D) -> void:
		if body == player or body.is_in_group("player") or body.name == "CharacterBody2D":
			_perto_comunicador = false
			if is_instance_valid(label_dica) and not _no_portal_final and not is_instance_valid(_fragmento_proximo):
				label_dica.visible = false
	)


func _on_aproximou_do_et(body: Node2D) -> void:
	if _cutscene_et_disparada:
		return
	if not (body == player or body.is_in_group("player") or body.name == "CharacterBody2D"):
		return
	_cutscene_et_disparada = true

	if is_instance_valid(player):
		player.set("bloqueado", true)

	if is_instance_valid(_sprite_et):
		_sprite_et.texture = load("res://assets/sidequest_quixada/novos/et_alerta.png") as Texture2D
		var tw: Tween = create_tween()
		tw.tween_property(_sprite_et, "modulate", Color(0.5, 1.0, 0.95, 1.0), 0.2)
		tw.tween_property(_sprite_et, "modulate", Color.WHITE, 0.2)
		tw.tween_property(_sprite_et, "position:y", _sprite_et.position.y - 60.0, 0.7)
		tw.parallel().tween_property(_sprite_et, "modulate:a", 0.0, 0.7)

	_mostrar_aviso("★ Você flagrou o ET colhendo cristais! Ele soltou um sinal de alerta — FUJA das luzes, colete as 3 peças [ E ] e use o Comunicador!", 5.5)
	get_tree().create_timer(1.3).timeout.connect(func() -> void:
		if is_instance_valid(player) and not _minigame_radio_aberto:
			player.set("bloqueado", false)
	)


# ==============================================================================
# ATO 3 — MINIGAME: SINTONIZADOR DE FREQUÊNCIA CÓSMICA
# ==============================================================================

func _process(delta: float) -> void:
	if not _minigame_radio_aberto or _comunicador_sintonizado:
		return
	_fase_onda += delta * 5.0
	if is_instance_valid(_osciloscopio):
		_osciloscopio.queue_redraw()
	if _todas_pecas_encaixadas() and is_instance_valid(_slider_freq):
		var diff: float = absf(_slider_freq.value - _freq_alvo)
		if diff <= 0.16:
			_tempo_alinhado += delta
			var pct: float = clampf(_tempo_alinhado / 2.0, 0.0, 1.0)
			if is_instance_valid(_barra_sintonia):
				_barra_sintonia.value = 50.0 + pct * 50.0
			if is_instance_valid(_label_status_radio):
				_label_status_radio.text = "Sinal alinhado! Mantenha firme... %d%%" % int(pct * 100.0)
			if _tempo_alinhado >= 2.0:
				_concluir_minigame_radio()
		else:
			_tempo_alinhado = maxf(0.0, _tempo_alinhado - delta * 0.7)
			if is_instance_valid(_barra_sintonia):
				_barra_sintonia.value = 50.0 + (_tempo_alinhado / 2.0) * 50.0


func _input(event: InputEvent) -> void:
	if not _minigame_radio_aberto or _comunicador_sintonizado:
		return
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_ao_clicar_peca_radio(mb.position)
			else:
				_ao_soltar_peca_radio(mb.position)
	elif event is InputEventMouseMotion and _arrastando_peca != "" and is_instance_valid(_icone_arraste_qx):
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		_icone_arraste_qx.global_position = mm.position - _icone_arraste_qx.size * 0.5


func _todas_pecas_encaixadas() -> bool:
	return bool(_pecas_encaixadas["cristal"]) and bool(_pecas_encaixadas["valvula"]) and bool(_pecas_encaixadas["fio"])


func _abrir_minigame_radio() -> void:
	if _minigame_radio_aberto:
		return
	_minigame_radio_aberto = true
	_pecas_encaixadas = {"cristal": false, "valvula": false, "fio": false}
	_arrastando_peca = ""
	_tempo_alinhado = 0.0
	if is_instance_valid(player):
		player.set("bloqueado", true)
	if not is_instance_valid(_layer_radio):
		_construir_ui_radio()
	_painel_radio.visible = true
	if is_instance_valid(_slider_freq):
		_slider_freq.editable = false
		_slider_freq.value = 1.2
	if is_instance_valid(_barra_sintonia):
		_barra_sintonia.value = 0.0
	if is_instance_valid(_label_status_radio):
		_label_status_radio.text = "Arraste o Cristal para o 1º compartimento do rádio, e a Válvula + Fio de Cobre para o 2º!"


func _construir_ui_radio() -> void:
	var base_qx: String = "res://assets/sidequest_quixada/novos/"
	_layer_radio = CanvasLayer.new()
	_layer_radio.layer = 20
	add_child(_layer_radio)

	_painel_radio = ColorRect.new()
	_painel_radio.set_anchors_preset(Control.PRESET_FULL_RECT)
	_painel_radio.color = Color(0.03, 0.05, 0.1, 0.88)
	_layer_radio.add_child(_painel_radio)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_painel_radio.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(640, 480)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.11, 0.16, 0.97)
	sb.border_width_left = 3
	sb.border_width_top = 3
	sb.border_width_right = 3
	sb.border_width_bottom = 3
	sb.border_color = Color(0.35, 0.85, 0.95, 0.95)
	sb.corner_radius_top_left = 10
	sb.corner_radius_top_right = 10
	sb.corner_radius_bottom_right = 10
	sb.corner_radius_bottom_left = 10
	sb.content_margin_left = 20.0
	sb.content_margin_right = 20.0
	sb.content_margin_top = 12.0
	sb.content_margin_bottom = 12.0
	card.add_theme_stylebox_override("panel", sb)
	center.add_child(card)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	card.add_child(vbox)

	var titulo := Label.new()
	titulo.text = "Sintonizador de Frequência Cósmica • Quixadá"
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_override("font", FONTE_QX)
	titulo.add_theme_font_size_override("font_size", 13)
	titulo.add_theme_color_override("font_color", Color(0.55, 0.95, 1.0, 1.0))
	vbox.add_child(titulo)

	# Osciloscópio com 2 ondas senoidais
	_osciloscopio = Control.new()
	_osciloscopio.custom_minimum_size = Vector2(560, 82)
	_osciloscopio.draw.connect(_desenhar_ondas_osciloscopio)
	vbox.add_child(_osciloscopio)

	# Slider de sintonia (desbloqueado após encaixar as 3 peças nos 2 compartimentos do rádio)
	_slider_freq = HSlider.new()
	_slider_freq.min_value = 1.0
	_slider_freq.max_value = 4.5
	_slider_freq.step = 0.05
	_slider_freq.value = 1.2
	_slider_freq.editable = false
	_slider_freq.custom_minimum_size = Vector2(540, 22)
	vbox.add_child(_slider_freq)

	_barra_sintonia = ProgressBar.new()
	_barra_sintonia.min_value = 0.0
	_barra_sintonia.max_value = 100.0
	_barra_sintonia.custom_minimum_size = Vector2(540, 12)
	_barra_sintonia.show_percentage = false
	vbox.add_child(_barra_sintonia)

	_label_status_radio = Label.new()
	_label_status_radio.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label_status_radio.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label_status_radio.add_theme_font_override("font", FONTE_QX)
	_label_status_radio.add_theme_font_size_override("font_size", 10)
	_label_status_radio.add_theme_color_override("font_color", Color(0.92, 0.96, 1.0, 1.0))
	vbox.add_child(_label_status_radio)

	# Rádio Grande no centro com 2 zonas de encaixe diretamente sobre os 2 buracos do rádio!
	var radio_stage := Control.new()
	radio_stage.custom_minimum_size = Vector2(300, 175)
	var center_radio := CenterContainer.new()
	center_radio.add_child(radio_stage)
	vbox.add_child(center_radio)

	var img_radio := TextureRect.new()
	img_radio.texture = load(base_qx + "comunicador_bancada.png") as Texture2D
	img_radio.position = Vector2(20, 0)
	img_radio.size = Vector2(260, 175)
	img_radio.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	img_radio.mouse_filter = Control.MOUSE_FILTER_IGNORE
	radio_stage.add_child(img_radio)

	_slots_radio.clear()
	# Buraco 1 (Esquerda): somente o Cristal Brilhante (ajustado ao quadrado do rádio)
	var slot_esq := PanelContainer.new()
	slot_esq.position = Vector2(78, 66)
	slot_esq.size = Vector2(44, 40)
	var sb_sl := StyleBoxFlat.new()
	sb_sl.bg_color = Color(0.05, 0.16, 0.22, 0.48)
	sb_sl.border_width_left = 2
	sb_sl.border_width_top = 2
	sb_sl.border_width_right = 2
	sb_sl.border_width_bottom = 2
	sb_sl.border_color = Color(0.35, 0.9, 1.0, 0.9)
	slot_esq.add_theme_stylebox_override("panel", sb_sl)
	var lb1 := Label.new()
	lb1.name = "Lbl"
	lb1.text = "CRISTAL"
	lb1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lb1.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lb1.add_theme_font_override("font", FONTE_QX)
	lb1.add_theme_font_size_override("font_size", 7)
	lb1.add_theme_color_override("font_color", Color(0.75, 0.98, 1.0, 1.0))
	slot_esq.add_child(lb1)
	radio_stage.add_child(slot_esq)
	_slots_radio["cristal"] = slot_esq

	# Buraco 2 (Direita): Válvula + Fio de Cobre juntos (ajustado ao quadrado do rádio)
	var slot_dir := PanelContainer.new()
	slot_dir.position = Vector2(128, 66)
	slot_dir.size = Vector2(44, 40)
	slot_dir.add_theme_stylebox_override("panel", sb_sl.duplicate())
	var lb2 := Label.new()
	lb2.name = "Lbl"
	lb2.text = "VÁLV.\n+ FIO"
	lb2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lb2.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lb2.add_theme_font_override("font", FONTE_QX)
	lb2.add_theme_font_size_override("font_size", 7)
	lb2.add_theme_color_override("font_color", Color(1.0, 0.92, 0.6, 1.0))
	slot_dir.add_child(lb2)
	radio_stage.add_child(slot_dir)
	_slots_radio["valvula"] = slot_dir
	_slots_radio["fio"] = slot_dir

	# Bandeja com as 3 peças arrastáveis
	var row_cards := HBoxContainer.new()
	row_cards.alignment = BoxContainer.ALIGNMENT_CENTER
	row_cards.add_theme_constant_override("separation", 18)
	vbox.add_child(row_cards)

	var pecas_def: Array[Dictionary] = [
		{"id": "cristal", "nome": "Cristal", "tex": base_qx + "peca_cristal.png"},
		{"id": "valvula", "nome": "Válvula", "tex": base_qx + "peca_valvula.png"},
		{"id": "fio", "nome": "Fio de Cobre", "tex": base_qx + "peca_fio.png"},
	]
	_cards_pecas.clear()
	for d: Dictionary in pecas_def:
		var pc := PanelContainer.new()
		pc.custom_minimum_size = Vector2(140, 62)
		var vb := VBoxContainer.new()
		vb.alignment = BoxContainer.ALIGNMENT_CENTER
		pc.add_child(vb)
		var ic := TextureRect.new()
		ic.texture = load(String(d["tex"])) as Texture2D
		ic.custom_minimum_size = Vector2(32, 32)
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_child(ic)
		var lb := Label.new()
		lb.text = String(d["nome"])
		lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lb.add_theme_font_override("font", FONTE_QX)
		lb.add_theme_font_size_override("font_size", 9)
		lb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_child(lb)
		pc.set_meta("tex_path", String(d["tex"]))
		row_cards.add_child(pc)
		_cards_pecas[String(d["id"])] = pc

	_icone_arraste_qx = TextureRect.new()
	_icone_arraste_qx.size = Vector2(48, 48)
	_icone_arraste_qx.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icone_arraste_qx.visible = false
	_icone_arraste_qx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer_radio.add_child(_icone_arraste_qx)


func _desenhar_ondas_osciloscopio() -> void:
	if not is_instance_valid(_osciloscopio):
		return
	var sz: Vector2 = _osciloscopio.size
	_osciloscopio.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.03, 0.08, 0.1, 1.0))
	var pts_alvo := PackedVector2Array()
	var pts_player := PackedVector2Array()
	var f_player: float = _slider_freq.value if is_instance_valid(_slider_freq) else 1.2
	for x: int in range(0, int(sz.x), 6):
		var t: float = float(x) / sz.x * TAU
		var y_alvo: float = sz.y * 0.5 + sin(t * _freq_alvo + _fase_onda) * (sz.y * 0.34)
		var y_pl: float = sz.y * 0.5 + sin(t * f_player + _fase_onda) * (sz.y * 0.34)
		pts_alvo.append(Vector2(x, y_alvo))
		pts_player.append(Vector2(x, y_pl))
	_osciloscopio.draw_polyline(pts_alvo, Color(0.3, 0.92, 1.0, 0.85), 2.5)
	if _todas_pecas_encaixadas():
		var cor_pl: Color = Color(0.4, 1.0, 0.55, 1.0) if absf(f_player - _freq_alvo) <= 0.16 else Color(1.0, 0.82, 0.3, 0.95)
		_osciloscopio.draw_polyline(pts_player, cor_pl, 2.5)


func _ao_clicar_peca_radio(pos: Vector2) -> void:
	if _todas_pecas_encaixadas():
		return
	for id_p: String in _cards_pecas.keys():
		if bool(_pecas_encaixadas[id_p]):
			continue
		var c: Control = _cards_pecas[id_p] as Control
		if is_instance_valid(c) and c.get_global_rect().has_point(pos):
			_arrastando_peca = id_p
			_icone_arraste_qx.texture = load(String(c.get_meta("tex_path"))) as Texture2D
			_icone_arraste_qx.global_position = pos - _icone_arraste_qx.size * 0.5
			_icone_arraste_qx.visible = true
			return


func _ao_soltar_peca_radio(pos: Vector2) -> void:
	if _arrastando_peca == "":
		return
	var id_p: String = _arrastando_peca
	_arrastando_peca = ""
	if is_instance_valid(_icone_arraste_qx):
		_icone_arraste_qx.visible = false
	var slot: Control = _slots_radio.get(id_p) as Control
	if is_instance_valid(slot) and slot.get_global_rect().grow(24.0).has_point(pos):
		_pecas_encaixadas[id_p] = true
		var lb: Label = slot.get_node_or_null("Lbl") as Label
		if is_instance_valid(lb):
			if id_p == "cristal":
				lb.text = "✓ CRISTAL"
				lb.add_theme_color_override("font_color", Color(0.45, 1.0, 0.6, 1.0))
			elif bool(_pecas_encaixadas["valvula"]) and bool(_pecas_encaixadas["fio"]):
				lb.text = "✓ VÁLVULA\n+ FIO"
				lb.add_theme_color_override("font_color", Color(0.45, 1.0, 0.6, 1.0))
			else:
				lb.text = "✓ 1/2\nFALTA 1"
				lb.add_theme_color_override("font_color", Color(1.0, 0.92, 0.5, 1.0))
		var c: Control = _cards_pecas.get(id_p) as Control
		if is_instance_valid(c):
			c.modulate = Color(0.4, 0.4, 0.4, 0.45)
		var qtd: int = int(bool(_pecas_encaixadas["cristal"])) + int(bool(_pecas_encaixadas["valvula"])) + int(bool(_pecas_encaixadas["fio"]))
		if is_instance_valid(_barra_sintonia):
			_barra_sintonia.value = float(qtd) * 16.67
		if _todas_pecas_encaixadas():
			if is_instance_valid(_slider_freq):
				_slider_freq.editable = true
			if is_instance_valid(_label_status_radio):
				_label_status_radio.text = "Etapa 2: Arraste o controle de frequência até alinhar as duas ondas por 2 segundos!"


func _concluir_minigame_radio() -> void:
	_comunicador_sintonizado = true
	var sfx := AudioStreamPlayer.new()
	sfx.stream = SOM_VITORIA_QX
	sfx.bus = &"efeitos"
	add_child(sfx)
	sfx.play()
	sfx.finished.connect(sfx.queue_free)

	# Exibir painel de destaque com o ET acenando e a mensagem traduzida bem visível!
	var banner := PanelContainer.new()
	banner.set_anchors_preset(Control.PRESET_CENTER)
	banner.offset_left = -280.0
	banner.offset_top = -120.0
	banner.offset_right = 280.0
	banner.offset_bottom = 120.0
	var sb_b := StyleBoxFlat.new()
	sb_b.bg_color = Color(0.04, 0.14, 0.18, 0.98)
	sb_b.border_width_left = 4
	sb_b.border_width_top = 4
	sb_b.border_width_right = 4
	sb_b.border_width_bottom = 4
	sb_b.border_color = Color(0.4, 1.0, 0.72, 1.0)
	sb_b.corner_radius_top_left = 12
	sb_b.corner_radius_top_right = 12
	sb_b.corner_radius_bottom_right = 12
	sb_b.corner_radius_bottom_left = 12
	sb_b.content_margin_left = 20.0
	sb_b.content_margin_right = 20.0
	sb_b.content_margin_top = 16.0
	sb_b.content_margin_bottom = 16.0
	banner.add_theme_stylebox_override("panel", sb_b)
	_layer_radio.add_child(banner)

	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 18)
	banner.add_child(hb)

	var img_et := TextureRect.new()
	img_et.texture = load("res://assets/sidequest_quixada/novos/et_acenando.png") as Texture2D
	img_et.custom_minimum_size = Vector2(76, 96)
	img_et.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hb.add_child(img_et)

	var lbl_msg := Label.new()
	lbl_msg.text = "TRANSMISSÃO TRADUZIDA DO ET:\n\n\"Não tema, viajante da Terra da Luz.\nApenas colhemos cristais e seguimos em paz.\""
	lbl_msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_msg.custom_minimum_size = Vector2(390, 0)
	lbl_msg.add_theme_font_override("font", FONTE_QX)
	lbl_msg.add_theme_font_size_override("font_size", 12)
	lbl_msg.add_theme_color_override("font_color", Color(0.7, 1.0, 0.85, 1.0))
	hb.add_child(lbl_msg)

	var inv: Node = _garantir_inventory_manager()
	if is_instance_valid(inv) and inv.has_method("adicionar_item"):
		inv.call(
			"adicionar_item",
			"transmissao_et_quixada",
			"Transmissão de Quixadá",
			"\"Não tema, viajante da Terra da Luz. Apenas colhemos cristais e seguimos em paz.\"",
			"Lenda • Quixadá",
			"res://assets/sidequest_quixada/novos/et_acenando.png",
			1
		)

	get_tree().create_timer(4.2).timeout.connect(func() -> void:
		if is_instance_valid(banner):
			banner.queue_free()
		if is_instance_valid(_painel_radio):
			_painel_radio.visible = false
		_minigame_radio_aberto = false
		if is_instance_valid(player):
			player.set("bloqueado", false)
		_atualizar_portal()
		_mostrar_aviso("★ Transmissão registrada no Diário! O Portal Seguro ao lado está aberto [ E ] para voltar ao Museu!", 6.0)
	)
