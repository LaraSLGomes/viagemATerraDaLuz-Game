extends Node2D
## Controlador da ambientação do Museu (Museu da UNIFOR - Hub da História)
## Gerencia a atmosfera solene do museu, expansão com quadros históricos,
## figurantes estudantes, interação com quadros-portais e HUD/Opções.

const CENA_FASE_1: String = "res://cenas/fase_1.tscn"
const SOM_PORTAL: AudioStream = preload("res://audios/personagem/portal_quadro.ogg")
const SOM_AMBIENTE_PESSOAS: AudioStream = preload("res://audios/sounds/ambiente_pessoas.mp3")

var _em_transicao: bool = false
var _modal_aberto: bool = false

@onready var options_menu: Control = find_child("options_menu", true, false) as Control
@onready var btn_config: Button = find_child("BotaoConfiguracoesHUD", true, false) as Button
@onready var label_nome_player: Label = find_child("LabelNomePlayer", true, false) as Label
@onready var label_dica_interacao: Label = find_child("LabelDicaInteracao", true, false) as Label
@onready var player: CharacterBody2D = find_child("PlayerMuseu", true, false) as CharacterBody2D
@onready var area_portal_quadro: Area2D = find_child("AreaPortalQuadro", true, false) as Area2D

# Componentes do Modal de Obras Históricas
@onready var modal_quadro: Control = find_child("ModalQuadroHistorico", true, false) as Control
@onready var modal_textura: TextureRect = find_child("ModalTexturaObra", true, false) as TextureRect
@onready var modal_titulo: Label = find_child("ModalTituloObra", true, false) as Label
@onready var modal_autor: Label = find_child("ModalAutorObra", true, false) as Label
@onready var modal_descricao: RichTextLabel = find_child("ModalDescricaoObra", true, false) as RichTextLabel
@onready var modal_btn_fechar: Button = find_child("ModalBotaoFechar", true, false) as Button

var _jogador_proximo_quadro: bool = false


func _ready() -> void:
	_garantir_inventory_manager()

	if is_instance_valid(btn_config):
		btn_config.pressed.connect(_abrir_configuracoes)

	if is_instance_valid(options_menu):
		options_menu.visible = false
		if not options_menu.exit_options_menu.is_connected(_fechar_configuracoes):
			options_menu.exit_options_menu.connect(_fechar_configuracoes)

	if is_instance_valid(modal_btn_fechar):
		modal_btn_fechar.pressed.connect(fechar_modal_quadro)

	if is_instance_valid(modal_quadro):
		modal_quadro.visible = false

	# Instancia o personagem escolhido (Menino ou Menina)
	var sexo_escolhido: String = "masculino"
	var nome_heroi: String = "Bento"
	if Engine.has_singleton("Global") or has_node("/root/Global"):
		var g: Node = get_node("/root/Global")
		sexo_escolhido = str(g.sexo)
		nome_heroi = str(g.nome_personagem)

	# Se for menina e o PlayerMuseu atual for o menino padrão, substitui pela cena feminina
	var pular_intro_museu: bool = false
	if has_node("/root/Global"):
		var g_check: Node = get_node("/root/Global")
		pular_intro_museu = bool(g_check.get("intro_museu_concluida")) or bool(g_check.get("restaurar_posicao_salva")) or str(g_check.get("quadro_retorno_id")) != ""

	var player_existente: Node2D = get_node_or_null("PlayerMuseu") as Node2D
	if sexo_escolhido == "feminina":
		var pos_inicial: Vector2 = player_existente.position if is_instance_valid(player_existente) else Vector2(380, 520)
		var cena_fem: PackedScene = load("res://cenas/Personagem_menina.tscn")
		if cena_fem:
			if is_instance_valid(player_existente):
				player_existente.name = "PlayerMuseuAntigo"
				player_existente.queue_free()
			var novo_player: Node2D = cena_fem.instantiate() as Node2D
			novo_player.name = "PlayerMuseu"
			novo_player.position = pos_inicial
			novo_player.visible = pular_intro_museu
			novo_player.modulate.a = 1.0 if pular_intro_museu else 0.0
			add_child(novo_player)
			player = novo_player.find_child("CharacterBody2D", true, false) as CharacterBody2D
			var dialogo_node: Node = find_child("CanvasLayerDialogo", true, false)
			if is_instance_valid(dialogo_node):
				dialogo_node.set("player_root", novo_player)
				dialogo_node.set("player", player)
				if dialogo_node.has_method("_definir_bloqueio_jogador"):
					dialogo_node.call("_definir_bloqueio_jogador", not pular_intro_museu)

	if not is_instance_valid(player):
		player = find_child("CharacterBody2D", true, false) as CharacterBody2D

	# Restaura posição salva ao carregar um jogo do SaveManager
	if has_node("/root/Global"):
		var g_pos: Node = get_node("/root/Global")
		if bool(g_pos.get("restaurar_posicao_salva")):
			var pos_salva: Vector2 = g_pos.get("posicao_jogador_salva")
			g_pos.set("restaurar_posicao_salva", false)
			if is_instance_valid(player):
				player.global_position = pos_salva
				var p_pai: Node = player.get_parent()
				if p_pai is Node2D and p_pai != self:
					(p_pai as Node2D).visible = true
					(p_pai as Node2D).modulate.a = 1.0
				player.set("bloqueado", false)

	# Atualiza o nome do protagonista personalizado
	if is_instance_valid(label_nome_player):
		label_nome_player.text = "Expedição: %s" % nome_heroi

	if is_instance_valid(area_portal_quadro):
		area_portal_quadro.body_entered.connect(_on_portal_body_entered)
		area_portal_quadro.body_exited.connect(_on_portal_body_exited)

	if is_instance_valid(label_dica_interacao):
		label_dica_interacao.visible = false

	# Retorno triunfal saindo da moldura do quadro após concluir a missão
	if Engine.has_singleton("Global") or has_node("/root/Global"):
		var g: Node = get_node("/root/Global")
		var retorno_id: String = str(g.get("quadro_retorno_id"))
		if retorno_id == "jangadeiros":
			g.set("quadro_retorno_id", "")
			var quadro_ref: Node2D = find_child("Quadro1_Jangadeiros", true, false) as Node2D
			var target_pos: Vector2 = quadro_ref.position if is_instance_valid(quadro_ref) else Vector2(1250, 430)
			var player_node: Node2D = player.get_parent() if is_instance_valid(player) and player.get_parent() is Node2D and player.get_parent() != self else player
			if is_instance_valid(player_node):
				player_node.position = Vector2(target_pos.x, 520)
				player_node.visible = true
				player_node.modulate.a = 0.0
				var tween_saida: Tween = create_tween().set_parallel(true)
				tween_saida.tween_property(player_node, "modulate:a", 1.0, 0.6)
				tween_saida.tween_property(player_node, "position:y", 520.0, 0.6).from(target_pos.y - 40.0)


func _unhandled_input(event: InputEvent) -> void:
	if _modal_aberto:
		if event.is_action_pressed("ui_cancel") or event.is_action_pressed("ui_accept"):
			fechar_modal_quadro()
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

	if _jogador_proximo_quadro and not _em_transicao and not _modal_aberto:
		if event.is_action_pressed("jump") or event.is_action_pressed("ui_accept"):
			_entrar_no_quadro_portal()
			get_viewport().set_input_as_handled()


func _on_portal_body_entered(body: Node2D) -> void:
	if body == player or body.is_in_group("player"):
		_jogador_proximo_quadro = true
		if is_instance_valid(label_dica_interacao):
			label_dica_interacao.visible = true


func _on_portal_body_exited(body: Node2D) -> void:
	if body == player or body.is_in_group("player"):
		_jogador_proximo_quadro = false
		if is_instance_valid(label_dica_interacao):
			label_dica_interacao.visible = false


func _entrar_no_quadro_portal() -> void:
	_em_transicao = true
	var sfx: AudioStreamPlayer = AudioStreamPlayer.new()
	sfx.stream = SOM_PORTAL
	sfx.bus = &"efeitos"
	add_child(sfx)
	sfx.play()

	var tween: Tween = create_tween().set_parallel(true)
	var fade_overlay: ColorRect = find_child("FadeTransicao", true, false) as ColorRect
	if is_instance_valid(fade_overlay):
		fade_overlay.visible = true
		tween.tween_property(fade_overlay, "modulate:a", 1.0, 0.5)
	tween.chain().tween_callback(func() -> void:
		get_tree().change_scene_to_file(CENA_FASE_1)
	)


func exibir_modal_quadro(dados: Dictionary) -> void:
	if not is_instance_valid(modal_quadro):
		return
		
	_modal_aberto = true
	_bloquear_player(true)
	
	if is_instance_valid(modal_titulo):
		modal_titulo.text = dados.get("titulo", "Obra Histórica")
	if is_instance_valid(modal_autor):
		modal_autor.text = "%s • %s" % [dados.get("autor", ""), dados.get("ano", "")]
	if is_instance_valid(modal_descricao):
		modal_descricao.text = dados.get("descricao", "")
	if is_instance_valid(modal_textura):
		var tex: Texture2D = dados.get("textura_hd", null)
		if tex == null:
			tex = dados.get("textura", null)
		modal_textura.texture = tex

	# Registra a descoberta da obra no Diário Mágico
	var inv: Node = _garantir_inventory_manager()
	if is_instance_valid(inv) and inv.has_method("registrar_descoberta_diario"):
		inv.call(
			"registrar_descoberta_diario",
			"quadro_" + str(dados.get("id", "obra")),
			str(dados.get("titulo", "Obra do Museu")),
			"%s • %s" % [str(dados.get("autor", "")), str(dados.get("ano", ""))],
			str(dados.get("descricao", ""))
		)
		
	modal_quadro.visible = true
	modal_quadro.modulate.a = 0.0
	modal_quadro.scale = Vector2(0.92, 0.92)
	modal_quadro.pivot_offset = modal_quadro.size * 0.5
	
	var tween: Tween = create_tween().set_parallel(true)
	tween.tween_property(modal_quadro, "modulate:a", 1.0, 0.25).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(modal_quadro, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	
	if is_instance_valid(modal_btn_fechar):
		modal_btn_fechar.grab_focus()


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


func fechar_modal_quadro() -> void:
	if not is_instance_valid(modal_quadro) or not _modal_aberto:
		return
		
	var tween: Tween = create_tween().set_parallel(true)
	tween.tween_property(modal_quadro, "modulate:a", 0.0, 0.2)
	tween.tween_property(modal_quadro, "scale", Vector2(0.94, 0.94), 0.2)
	tween.chain().tween_callback(func() -> void:
		modal_quadro.visible = false
		_modal_aberto = false
		_bloquear_player(false)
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
