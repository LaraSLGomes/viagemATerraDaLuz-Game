extends Node2D
## Mini-game / Side Quest: O Mistério das Luzes de Quixadá — Fuga dos OVNIs!
## O jogador percorre a trilha noturna dos monólitos fugindo dos feixes de luz dos OVNIs no céu,
## coleta 3 Fragmentos Estelares com [ E ] (entrando no InventoryManager) e alcança o Portal Seguro.

const CENA_MUSEU: String = "res://cenas/museu_fase.tscn"
const SOM_PORTAL: AudioStream = preload("res://audios/personagem/portal_quadro.ogg")
const SOM_COLETA: AudioStream = preload("res://audios/sounds/sfx_descoberta.mp3")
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
var _tween_aviso: Tween
var _tween_obj: Tween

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
	if _em_transicao:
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
	if _em_transicao:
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
		if _no_portal_final:
			if _fragmentos_coletados >= TOTAL_FRAGMENTOS:
				_concluir_e_voltar_museu()
			else:
				_mostrar_aviso("Colete os 3 Fragmentos Estelares (%d/3) desviando dos OVNIs antes de voltar!" % _fragmentos_coletados, 3.6)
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
		if is_instance_valid(player):
			player.set("bloqueado", false)
