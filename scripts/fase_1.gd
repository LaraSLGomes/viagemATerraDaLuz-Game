extends Node2D
## Controlador da Fase 1: Jangadas e Liberdade • 1884 (Dragão do Mar)
## Cenário organizado em camadas (céu, horizonte, mar, areia e cais de madeira contínuo),
## objetivo jogável claro (coletar 3 fragmentos históricos com E e chegar ao fim do cais)
## e transição suave de retorno ao Museu com atualização do progresso global e do Diário.

const CENA_MUSEU: String = "res://cenas/museu_fase.tscn"
const SOM_PORTAL: AudioStream = preload("res://audios/personagem/portal_quadro.ogg")
const TOTAL_ITENS: int = 3
const LIMITE_CAMERA_DIREITA: int = 4560

var _em_transicao: bool = false
var _dialogo_ativo: bool = false
var _itens_coletados: int = 0
var _jogador_no_portal_retorno: bool = false
var _falas_atuais: Array[String] = []
var _indice_fala: int = 0
var _digitando_texto: bool = false
var _tween_texto: Tween
var _tween_feedback: Tween
var _tween_objetivo: Tween

@onready var options_menu: Control = find_child("options_menu", true, false) as Control
@onready var btn_config: Button = find_child("BotaoConfiguracoesHUD", true, false) as Button
@onready var label_itens: Label = find_child("LabelItens", true, false) as Label
@onready var label_objetivo_atual: Label = find_child("LabelObjetivoAtual", true, false) as Label
@onready var label_nome_player: Label = find_child("LabelNomePlayer", true, false) as Label
@onready var card_objetivo_entrada: Control = find_child("CardObjetivoEntrada", true, false) as Control
@onready var label_feedback_coleta: Label = find_child("LabelFeedbackColeta", true, false) as Label
@onready var fade_transicao: ColorRect = find_child("FadeTransicao", true, false) as ColorRect
@onready var player: CharacterBody2D = find_child("PlayerFase1", true, false) as CharacterBody2D

# Diálogo com NPC
@onready var painel_dialogo: Control = find_child("PainelDialogoFase1", true, false) as Control
@onready var label_autor_fala: Label = find_child("LabelNomeNPC", true, false) as Label
@onready var label_texto_fala: RichTextLabel = find_child("RichTextLabelFala", true, false) as RichTextLabel
@onready var label_indicador_fala: Label = find_child("LabelIndicadorFala", true, false) as Label

# Ponto Final / Portal de Conclusão
@onready var area_portal_retorno: Area2D = find_child("AreaPortalRetorno", true, false) as Area2D
@onready var luz_portal_retorno: PointLight2D = find_child("LuzPortalRetorno", true, false) as PointLight2D
@onready var particulas_portal: CPUParticles2D = find_child("ParticulasPortal", true, false) as CPUParticles2D
@onready var label_placa_portal: Label = find_child("LabelPlacaPortal", true, false) as Label
@onready var label_dica_portal: Label = find_child("LabelDicaPortal", true, false) as Label


func _ready() -> void:
	_garantir_inventory_manager()

	if is_instance_valid(btn_config):
		btn_config.pressed.connect(_abrir_configuracoes)

	if is_instance_valid(options_menu):
		options_menu.visible = false
		if not options_menu.exit_options_menu.is_connected(_fechar_configuracoes):
			options_menu.exit_options_menu.connect(_fechar_configuracoes)

	if is_instance_valid(painel_dialogo):
		painel_dialogo.visible = false

	if is_instance_valid(label_dica_portal):
		label_dica_portal.visible = false

	if is_instance_valid(label_feedback_coleta):
		label_feedback_coleta.visible = false
		label_feedback_coleta.modulate.a = 0.0

	# Conecta os 3 fragmentos históricos coletáveis da fase
	for col: Node in get_tree().get_nodes_in_group("colecionavel"):
		if col.has_signal("coletado"):
			col.connect("coletado", _on_item_coletado)

	if is_instance_valid(area_portal_retorno):
		area_portal_retorno.body_entered.connect(_on_portal_retorno_entered)
		area_portal_retorno.body_exited.connect(_on_portal_retorno_exited)

	# Lê personagem e atualiza estado da fase atual
	var sexo_escolhido: String = "masculino"
	var nome_heroi: String = "Bento"
	var g: Node = get_node_or_null("/root/Global")
	if is_instance_valid(g):
		sexo_escolhido = str(g.sexo)
		nome_heroi = str(g.nome_personagem)
		g.set("fase_atual", "fase_1")
		g.set("cena_atual_path", "res://cenas/fase_1.tscn")

	# Instancia o avatar escolhido (menino ou menina)
	var player_existente: Node2D = find_child("PlayerFase1", true, false) as Node2D
	if sexo_escolhido == "feminina":
		var pos_inicial: Vector2 = player_existente.position if is_instance_valid(player_existente) else Vector2(220, 468)
		var cena_fem: PackedScene = load("res://cenas/Personagem_menina.tscn") as PackedScene
		if cena_fem:
			var parent_node: Node = player_existente.get_parent() if is_instance_valid(player_existente) else self
			if is_instance_valid(player_existente):
				player_existente.name = "PlayerFase1Antigo"
				player_existente.queue_free()
			var novo_player: Node2D = cena_fem.instantiate() as Node2D
			novo_player.name = "PlayerFase1"
			novo_player.position = pos_inicial
			parent_node.add_child(novo_player)
			player = novo_player.find_child("CharacterBody2D", true, false) as CharacterBody2D

	if not is_instance_valid(player):
		player = find_child("CharacterBody2D", true, false) as CharacterBody2D

	# Ajusta limite horizontal da câmera para não ultrapassar o cais
	if is_instance_valid(player):
		var cam: Camera2D = player.find_child("Camera2D", true, false) as Camera2D
		if is_instance_valid(cam):
			cam.limit_left = 0
			cam.limit_right = LIMITE_CAMERA_DIREITA
			cam.limit_top = 0
			cam.limit_bottom = 768

	# Restaura posição salva caso tenha vindo do SaveManager
	if is_instance_valid(g) and bool(g.get("restaurar_posicao_salva")):
		var pos_salva: Vector2 = g.get("posicao_jogador_salva")
		g.set("restaurar_posicao_salva", false)
		if is_instance_valid(player):
			player.global_position = pos_salva

	if is_instance_valid(label_nome_player):
		label_nome_player.text = "Herói: %s" % nome_heroi

	_atualizar_hud()
	_atualizar_estado_portal_final()
	_executar_fade_in_inicial()
	_exibir_banner_objetivo_entrada()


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


func _executar_fade_in_inicial() -> void:
	if not is_instance_valid(fade_transicao):
		return
	fade_transicao.visible = true
	fade_transicao.modulate.a = 1.0
	var tween: Tween = create_tween()
	tween.tween_property(fade_transicao, "modulate:a", 0.0, 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_callback(func() -> void:
		if is_instance_valid(fade_transicao):
			fade_transicao.visible = false
	)


func _exibir_banner_objetivo_entrada() -> void:
	if not is_instance_valid(card_objetivo_entrada):
		return
	if is_instance_valid(_tween_objetivo):
		_tween_objetivo.kill()
	card_objetivo_entrada.visible = true
	card_objetivo_entrada.modulate.a = 0.0
	_tween_objetivo = create_tween()
	_tween_objetivo.tween_interval(0.35)
	_tween_objetivo.tween_property(card_objetivo_entrada, "modulate:a", 1.0, 0.35)
	_tween_objetivo.tween_interval(5.2)
	_tween_objetivo.tween_property(card_objetivo_entrada, "modulate:a", 0.0, 0.45)
	_tween_objetivo.tween_callback(func() -> void:
		if is_instance_valid(card_objetivo_entrada):
			card_objetivo_entrada.visible = false
	)


func _mostrar_feedback_coleta(mensagem: String, duracao: float = 4.0) -> void:
	if not is_instance_valid(label_feedback_coleta):
		return
	if is_instance_valid(card_objetivo_entrada) and card_objetivo_entrada.visible:
		card_objetivo_entrada.visible = false
	if is_instance_valid(_tween_feedback):
		_tween_feedback.kill()
	label_feedback_coleta.text = mensagem
	label_feedback_coleta.visible = true
	label_feedback_coleta.modulate.a = 0.0
	_tween_feedback = create_tween()
	_tween_feedback.tween_property(label_feedback_coleta, "modulate:a", 1.0, 0.2)
	_tween_feedback.tween_interval(duracao)
	_tween_feedback.tween_property(label_feedback_coleta, "modulate:a", 0.0, 0.35)
	_tween_feedback.tween_callback(func() -> void:
		if is_instance_valid(label_feedback_coleta):
			label_feedback_coleta.visible = false
	)


func pode_interagir_na_fase() -> bool:
	if _em_transicao or _dialogo_ativo:
		return false
	if is_instance_valid(options_menu) and options_menu.visible:
		return false
	var inv: Node = get_node_or_null("/root/InventoryManager")
	if is_instance_valid(inv) and inv.has_method("esta_aberta") and bool(inv.call("esta_aberta")):
		return false
	return true


func _eh_tecla_interagir(event: InputEvent) -> bool:
	if InputMap.has_action("interagir") and event.is_action_pressed("interagir"):
		return true
	if event is InputEventKey and event.is_pressed() and not event.is_echo():
		var k: InputEventKey = event as InputEventKey
		if k.keycode == KEY_E or k.physical_keycode == KEY_E:
			return true
	return false


func _unhandled_input(event: InputEvent) -> void:
	if _dialogo_ativo:
		if event.is_action_pressed("ui_accept") or event.is_action_pressed("jump") or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
			_avancar_dialogo()
			get_viewport().set_input_as_handled()
			return

	if event.is_action_pressed("ui_cancel"):
		if is_instance_valid(options_menu):
			if options_menu.visible:
				_fechar_configuracoes()
			elif pode_interagir_na_fase():
				_abrir_configuracoes()
			get_viewport().set_input_as_handled()
			return

	if _jogador_no_portal_retorno and pode_interagir_na_fase():
		if _eh_tecla_interagir(event):
			if _itens_coletados >= TOTAL_ITENS:
				_voltar_ao_museu()
			else:
				_mostrar_feedback_coleta("Ainda faltam fragmentos históricos (%d/%d)! Explore a praia e o cais e colete todos com [ E ]." % [_itens_coletados, TOTAL_ITENS], 4.0)
			get_viewport().set_input_as_handled()


func _on_item_coletado(_tipo: String, _pts: int, nome_item: String = "Fragmento Histórico") -> void:
	_itens_coletados = mini(TOTAL_ITENS, _itens_coletados + 1)
	_atualizar_hud()
	_atualizar_estado_portal_final()

	if _itens_coletados >= TOTAL_ITENS:
		_mostrar_feedback_coleta("★ Todos os 3 fragmentos coletados (%s)! Siga até o portal dourado no fim do cais e aperte [ E ]!" % nome_item, 5.5)
	else:
		_mostrar_feedback_coleta("+1 Fragmento coletado: %s (%d/%d) — guardado na Mochila [ F ]" % [nome_item, _itens_coletados, TOTAL_ITENS], 3.8)


func _atualizar_hud() -> void:
	if is_instance_valid(label_itens):
		label_itens.text = "Fragmentos Históricos: %d/%d" % [_itens_coletados, TOTAL_ITENS]
	if is_instance_valid(label_objetivo_atual):
		if _itens_coletados >= TOTAL_ITENS:
			label_objetivo_atual.text = "Objetivo: Concluído! Siga ao portal no fim do cais [ E ]"
			label_objetivo_atual.add_theme_color_override("font_color", Color(0.65, 1.0, 0.72, 1.0))
		else:
			label_objetivo_atual.text = "Objetivo: Colete %d/3 fragmentos históricos com [ E ]" % _itens_coletados
			label_objetivo_atual.add_theme_color_override("font_color", Color(1.0, 0.88, 0.48, 1.0))


func _atualizar_estado_portal_final() -> void:
	var liberado: bool = _itens_coletados >= TOTAL_ITENS
	if is_instance_valid(particulas_portal):
		particulas_portal.emitting = liberado
	if is_instance_valid(luz_portal_retorno):
		luz_portal_retorno.energy = 1.85 if liberado else 0.45
		luz_portal_retorno.color = Color(1.0, 0.9, 0.42, 1.0) if liberado else Color(0.65, 0.72, 0.85, 1.0)
	if is_instance_valid(label_placa_portal):
		label_placa_portal.text = "PORTAL LIBERADO • [ E ]" if liberado else "PONTO FINAL (%d/%d)" % [_itens_coletados, TOTAL_ITENS]
	if _jogador_no_portal_retorno and is_instance_valid(label_dica_portal):
		label_dica_portal.text = "[ E ] Concluir Fase e Retornar ao Museu da UNIFOR" if liberado else "Colete os 3 fragmentos históricos (%d/%d) para ativar o retorno!" % [_itens_coletados, TOTAL_ITENS]


func abrir_dialogo_npc(nome_npc: String, falas: Array[String]) -> void:
	if falas.is_empty():
		return
	_dialogo_ativo = true
	_bloquear_player(true)
	_falas_atuais = falas
	_indice_fala = 0

	if is_instance_valid(label_autor_fala):
		label_autor_fala.text = nome_npc

	if is_instance_valid(painel_dialogo):
		painel_dialogo.visible = true
		painel_dialogo.modulate.a = 0.0
		var tween: Tween = create_tween()
		tween.tween_property(painel_dialogo, "modulate:a", 1.0, 0.2)

	_exibir_fala_atual()


func _exibir_fala_atual() -> void:
	if _indice_fala >= _falas_atuais.size():
		_concluir_dialogo()
		return

	var texto: String = _falas_atuais[_indice_fala]
	if is_instance_valid(label_texto_fala):
		label_texto_fala.text = texto
		label_texto_fala.visible_characters = 0

	if is_instance_valid(label_indicador_fala):
		label_indicador_fala.visible = false

	_digitando_texto = true
	if is_instance_valid(_tween_texto):
		_tween_texto.kill()

	var duracao: float = float(texto.length()) * 0.028
	_tween_texto = create_tween()
	_tween_texto.tween_property(label_texto_fala, "visible_characters", texto.length(), duracao)
	_tween_texto.tween_callback(func() -> void:
		_digitando_texto = false
		if is_instance_valid(label_indicador_fala):
			label_indicador_fala.visible = true
	)


func _avancar_dialogo() -> void:
	if _digitando_texto:
		if is_instance_valid(_tween_texto):
			_tween_texto.kill()
		_digitando_texto = false
		if is_instance_valid(label_texto_fala):
			label_texto_fala.visible_characters = -1
		if is_instance_valid(label_indicador_fala):
			label_indicador_fala.visible = true
	else:
		_indice_fala += 1
		_exibir_fala_atual()


func _concluir_dialogo() -> void:
	_dialogo_ativo = false
	if is_instance_valid(painel_dialogo):
		var tween: Tween = create_tween()
		tween.tween_property(painel_dialogo, "modulate:a", 0.0, 0.2)
		tween.tween_callback(func() -> void:
			painel_dialogo.visible = false
			_bloquear_player(false)
		)


func _on_portal_retorno_entered(body: Node2D) -> void:
	if body == player or body.is_in_group("player") or body.name == "CharacterBody2D":
		_jogador_no_portal_retorno = true
		_atualizar_estado_portal_final()
		if is_instance_valid(label_dica_portal):
			label_dica_portal.visible = true


func _on_portal_retorno_exited(body: Node2D) -> void:
	if body == player or body.is_in_group("player") or body.name == "CharacterBody2D":
		_jogador_no_portal_retorno = false
		if is_instance_valid(label_dica_portal):
			label_dica_portal.visible = false


func _voltar_ao_museu() -> void:
	if _em_transicao:
		return
	_em_transicao = true
	_bloquear_player(true)

	# 1. Salva a Fase 1 como concluída no estado global e prepara retorno em frente ao quadro
	var g: Node = get_node_or_null("/root/Global")
	if is_instance_valid(g):
		g.set("quadro_retorno_id", "jangadeiros")
		g.set("intro_museu_concluida", true)
		var concluidas_atual: Variant = g.get("fases_concluidas")
		var lista_typed: Array[String] = []
		if concluidas_atual is Array:
			for f in concluidas_atual:
				var fs: String = str(f)
				if not lista_typed.has(fs):
					lista_typed.append(fs)
		if not lista_typed.has("fase_1"):
			lista_typed.append("fase_1")
		g.set("fases_concluidas", lista_typed)

	# 2. Adiciona automaticamente o registro histórico da Fase 1 no Diário
	var inv: Node = _garantir_inventory_manager()
	if is_instance_valid(inv) and inv.has_method("sincronizar_fases_concluidas_no_diario"):
		inv.call("sincronizar_fases_concluidas_no_diario")

	# 3. Som mágico + Fade-out suave de retorno ao Museu
	var sfx: AudioStreamPlayer = AudioStreamPlayer.new()
	sfx.stream = SOM_PORTAL
	sfx.bus = &"efeitos"
	add_child(sfx)
	sfx.play()

	var tween: Tween = create_tween()
	if is_instance_valid(fade_transicao):
		fade_transicao.visible = true
		fade_transicao.modulate.a = 0.0
		tween.tween_property(fade_transicao, "modulate:a", 1.0, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tween.tween_callback(func() -> void:
		get_tree().change_scene_to_file(CENA_MUSEU)
	)


func _bloquear_player(bloquear: bool) -> void:
	if not is_instance_valid(player):
		player = find_child("CharacterBody2D", true, false) as CharacterBody2D
	if is_instance_valid(player):
		player.set("bloqueado", bloquear)


func _abrir_configuracoes() -> void:
	if is_instance_valid(options_menu):
		options_menu.visible = true
		options_menu.modulate.a = 0.0
		options_menu.scale = Vector2(0.96, 0.96)
		options_menu.pivot_offset = options_menu.size * 0.5
		var tween: Tween = create_tween().set_parallel(true)
		tween.tween_property(options_menu, "modulate:a", 1.0, 0.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tween.tween_property(options_menu, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _fechar_configuracoes() -> void:
	if is_instance_valid(options_menu):
		var tween: Tween = create_tween()
		tween.tween_property(options_menu, "modulate:a", 0.0, 0.15)
		tween.tween_callback(func() -> void: options_menu.visible = false)
