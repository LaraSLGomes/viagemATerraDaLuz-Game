extends Node2D
## Controlador da Fase 1: Jangadas e Liberdade • 1884 (Dragão do Mar)
## Plataforma 2D rica em contexto histórico na orla marítima de Fortaleza do séc. XIX.
## Possui coleta de itens, superação de barricadas/sacos de café,
## diálogo histórico com Chico da Matilde e portal de retorno triunfal ao Museu.

const CENA_MUSEU: String = "res://cenas/museu_fase.tscn"

var _em_transicao: bool = false
var _dialogo_ativo: bool = false
var _pontos_fase: int = 0
var _itens_coletados: int = 0
const TOTAL_ITENS: int = 3

@onready var options_menu: Control = find_child("options_menu", true, false) as Control
@onready var btn_config: Button = find_child("BotaoConfiguracoesHUD", true, false) as Button
@onready var label_pontos: Label = find_child("LabelPontos", true, false) as Label
@onready var label_itens: Label = find_child("LabelItens", true, false) as Label
@onready var label_nome_player: Label = find_child("LabelNomePlayer", true, false) as Label
@onready var player: CharacterBody2D = find_child("PlayerFase1", true, false) as CharacterBody2D

# Diálogo com NPC
@onready var painel_dialogo: Control = find_child("PainelDialogoFase1", true, false) as Control
@onready var label_autor_fala: Label = find_child("LabelNomeNPC", true, false) as Label
@onready var label_texto_fala: RichTextLabel = find_child("RichTextLabelFala", true, false) as RichTextLabel
@onready var label_indicador_fala: Label = find_child("LabelIndicadorFala", true, false) as Label

# Portal de Conclusão / Retorno
@onready var area_portal_retorno: Area2D = find_child("AreaPortalRetorno", true, false) as Area2D
@onready var label_dica_portal: Label = find_child("LabelDicaPortal", true, false) as Label

var _falas_atuais: Array[String] = []
var _indice_fala: int = 0
var _digitando_texto: bool = false
var _tween_texto: Tween
var _jogador_no_portal_retorno: bool = false


func _ready() -> void:
	if not has_node("/root/InventoryManager"):
		var script_inv: Script = load("res://scripts/InventoryManager.gd") as Script
		if script_inv != null:
			var novo_inv: Node = script_inv.new()
			novo_inv.name = "InventoryManager"
			get_tree().root.add_child(novo_inv)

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

	# Conecta todos os colecionáveis da fase
	for col: Node in get_tree().get_nodes_in_group("colecionavel"):
		if col.has_signal("coletado"):
			col.connect("coletado", _on_item_coletado)

	if is_instance_valid(area_portal_retorno):
		area_portal_retorno.body_entered.connect(_on_portal_retorno_entered)
		area_portal_retorno.body_exited.connect(_on_portal_retorno_exited)

	# Instancia o avatar modular (menino ou menina com as roupas e cabelos escolhidos)
	var sexo_escolhido: String = "masculino"
	var nome_heroi: String = "Bento"
	if Engine.has_singleton("Global") or has_node("/root/Global"):
		var g: Node = get_node("/root/Global")
		sexo_escolhido = str(g.sexo)
		nome_heroi = str(g.nome_personagem)

	var player_existente: Node2D = find_child("PlayerFase1", true, false) as Node2D
	if sexo_escolhido == "feminina":
		var pos_inicial: Vector2 = player_existente.position if is_instance_valid(player_existente) else Vector2(250, 520)
		var cena_fem: PackedScene = load("res://cenas/Personagem_menina.tscn")
		if cena_fem:
			var parent_node: Node = player_existente.get_parent() if is_instance_valid(player_existente) else self
			if is_instance_valid(player_existente):
				player_existente.queue_free()
			var novo_player: Node2D = cena_fem.instantiate() as Node2D
			novo_player.name = "PlayerFase1"
			novo_player.position = pos_inicial
			parent_node.add_child(novo_player)
			player = novo_player.find_child("CharacterBody2D", true, false) as CharacterBody2D

	if not is_instance_valid(player):
		player = find_child("CharacterBody2D", true, false) as CharacterBody2D

	if has_node("/root/Global"):
		var g_pos: Node = get_node("/root/Global")
		if bool(g_pos.get("restaurar_posicao_salva")):
			var pos_salva: Vector2 = g_pos.get("posicao_jogador_salva")
			g_pos.set("restaurar_posicao_salva", false)
			if is_instance_valid(player):
				player.global_position = pos_salva

	if is_instance_valid(label_nome_player):
		label_nome_player.text = "Herói: %s" % nome_heroi

	_atualizar_hud()


func _unhandled_input(event: InputEvent) -> void:
	if _dialogo_ativo:
		if event.is_action_pressed("ui_accept") or event.is_action_pressed("jump"):
			_avancar_dialogo()
			get_viewport().set_input_as_handled()
			return

	if event.is_action_pressed("ui_cancel"):
		if is_instance_valid(options_menu):
			if options_menu.visible:
				_fechar_configuracoes()
			else:
				_abrir_configuracoes()
			get_viewport().set_input_as_handled()
			return

	if _jogador_no_portal_retorno and not _em_transicao and not _dialogo_ativo:
		if event.is_action_pressed("jump") or event.is_action_pressed("ui_accept"):
			_voltar_ao_museu()
			get_viewport().set_input_as_handled()


func _on_item_coletado(tipo: String, pts: int) -> void:
	_pontos_fase += pts
	_itens_coletados += 1
	_atualizar_hud()


func _atualizar_hud() -> void:
	if is_instance_valid(label_pontos):
		label_pontos.text = "Pontos: %d" % _pontos_fase
	if is_instance_valid(label_itens):
		label_itens.text = "Artefatos Históricos: %d/%d" % [_itens_coletados, TOTAL_ITENS]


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

	var duracao: float = float(texto.length()) * 0.03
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
	if body == player or body.is_in_group("player"):
		_jogador_no_portal_retorno = true
		if is_instance_valid(label_dica_portal):
			label_dica_portal.visible = true


func _on_portal_retorno_exited(body: Node2D) -> void:
	if body == player or body.is_in_group("player"):
		_jogador_no_portal_retorno = false
		if is_instance_valid(label_dica_portal):
			label_dica_portal.visible = false


func _voltar_ao_museu() -> void:
	_em_transicao = true
	if Engine.has_singleton("Global") or has_node("/root/Global"):
		var g: Node = get_node("/root/Global")
		g.set("quadro_retorno_id", "jangadeiros")
		var concluidas: Array = g.get("fases_concluidas") if g.get("fases_concluidas") != null else []
		if not ("fase_1" in concluidas):
			concluidas.append("fase_1")
			g.set("fases_concluidas", concluidas)
	var inv: Node = get_node_or_null("/root/InventoryManager")
	if is_instance_valid(inv) and inv.has_method("sincronizar_fases_concluidas_no_diario"):
		inv.call("sincronizar_fases_concluidas_no_diario")

	var fade: ColorRect = find_child("FadeTransicao", true, false) as ColorRect
	var tween: Tween = create_tween()
	if is_instance_valid(fade):
		fade.visible = true
		tween.tween_property(fade, "modulate:a", 1.0, 0.5)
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
