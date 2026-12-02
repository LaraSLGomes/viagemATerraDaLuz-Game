extends Node2D
## Controlador da ambientação do Museu (Museu da UNIFOR - Hub Central)
## Gerencia a atmosfera solene do museu, quadros históricos interativos,
## progressão sequencial de quadros-portais, interação com a Professora Sofia,
## figurantes estudantes e HUD/Opções.

const CENA_FASE_1: String = "res://cenas/fase_1.tscn"
const CENA_ENCERRAMENTO: String = "res://cenas/tela_encerramento.tscn"
const SOM_PORTAL: AudioStream = preload("res://audios/personagem/portal_quadro.ogg")
const SOM_AMBIENTE_PESSOAS: AudioStream = preload("res://audios/sounds/ambiente_pessoas.mp3")
const TEX_DIARIO_MAO: Texture2D = preload("res://assets/ui_mochila/diario_magico.png")

const MAPA_QUADROS_RETORNO: Dictionary = {
	"jangadeiros": "Quadro1_DragaoDoMar",
	"fase_1": "Quadro1_DragaoDoMar",
	"cariri_lampiao": "Quadro5_CaririLampiao",
	"fase_2_cariri": "Quadro5_CaririLampiao",
	"seca_patu_1932": "Quadro6_SegredoPatu",
	"fase_3_patu": "Quadro6_SegredoPatu",
	"iracema": "Pedestal_Iracema",
	"fase_4_iracema": "Pedestal_Iracema",
	"quixada_luzes": "Vitrine_Quixada",
	"sidequest_quixada": "Vitrine_Quixada",
}

var _em_transicao: bool = false
var _modal_aberto: bool = false
var _jogador_proximo_professora: bool = false
var _primeiro_portal_despertado: bool = false
var _dados_quadro_atual: Dictionary = {}
var _tween_aviso: Tween

# Estado da Cena Final e Discurso de Encerramento
var _cutscene_final_ativa: bool = false
var _falas_finais: Array[Dictionary] = []
var _indice_fala_final: int = 0
var _digitando_final: bool = false
var _tween_texto_final: Tween
var _sprite_diario_mao: Sprite2D = null

@onready var options_menu: Control = find_child("options_menu", true, false) as Control
@onready var btn_config: Button = find_child("BotaoConfiguracoesHUD", true, false) as Button
@onready var label_nome_player: Label = find_child("LabelNomePlayer", true, false) as Label
@onready var label_dica_interacao: Label = find_child("LabelDicaInteracao", true, false) as Label
@onready var label_aviso_museu: Label = find_child("LabelAvisoMuseu", true, false) as Label
@onready var player: CharacterBody2D = find_child("PlayerMuseu", true, false) as CharacterBody2D
@onready var area_professora: Area2D = find_child("AreaProfessora", true, false) as Area2D
@onready var dialogo_layer: CanvasLayer = find_child("CanvasLayerDialogo", true, false) as CanvasLayer
@onready var professora_npc: Node2D = find_child("ProfessoraNPC", true, false) as Node2D
@onready var iluminacao_museu: CanvasModulate = find_child("IluminacaoMuseu", true, false) as CanvasModulate

# Componentes do Modal de Obras Históricas
@onready var modal_quadro: Control = find_child("ModalQuadroHistorico", true, false) as Control
@onready var modal_textura: TextureRect = find_child("ModalTexturaObra", true, false) as TextureRect
@onready var modal_titulo: Label = find_child("ModalTituloObra", true, false) as Label
@onready var modal_autor: Label = find_child("ModalAutorObra", true, false) as Label
@onready var modal_descricao: RichTextLabel = find_child("ModalDescricaoObra", true, false) as RichTextLabel
@onready var modal_btn_fechar: Button = find_child("ModalBotaoFechar", true, false) as Button
@onready var modal_btn_entrar_portal: Button = find_child("ModalBotaoEntrarPortal", true, false) as Button

# Componentes da Cena Final (Discurso do Protagonista)
@onready var painel_discurso_final: Control = find_child("PainelDiscursoFinal", true, false) as Control
@onready var icone_diario_discurso: TextureRect = find_child("IconeDiarioDiscurso", true, false) as TextureRect
@onready var label_falante_final: Label = find_child("LabelFalanteFinal", true, false) as Label
@onready var richtext_discurso_final: RichTextLabel = find_child("RichTextDiscursoFinal", true, false) as RichTextLabel
@onready var label_avancar_final: Label = find_child("LabelAvancarFinal", true, false) as Label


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

	if is_instance_valid(modal_btn_entrar_portal):
		modal_btn_entrar_portal.pressed.connect(_on_modal_entrar_portal_pressed)
		modal_btn_entrar_portal.visible = false

	if is_instance_valid(modal_quadro):
		modal_quadro.visible = false

	if is_instance_valid(label_aviso_museu):
		label_aviso_museu.visible = false
		label_aviso_museu.modulate.a = 0.0

	if is_instance_valid(dialogo_layer) and dialogo_layer.has_signal("guia_fechado"):
		dialogo_layer.connect("guia_fechado", _on_guia_intro_fechado)

	# Lê dados globais do personagem e progresso
	var sexo_escolhido: String = "masculino"
	var nome_heroi: String = "Bento"
	var pular_intro_museu: bool = false
	var retorno_id: String = ""
	var fases_ja_concluidas: Array = []

	var g: Node = get_node_or_null("/root/Global")
	if is_instance_valid(g):
		sexo_escolhido = str(g.sexo)
		nome_heroi = str(g.nome_personagem)
		g.set("fase_atual", "museu")
		g.set("cena_atual_path", "res://cenas/museu_fase.tscn")
		retorno_id = str(g.get("quadro_retorno_id"))
		var fc = g.get("fases_concluidas")
		if fc is Array:
			fases_ja_concluidas = fc
		pular_intro_museu = bool(g.get("intro_museu_concluida")) or bool(g.get("restaurar_posicao_salva")) or retorno_id != ""

	# Se o jogador já retornou de algum quadro ou já tem fases concluídas, o hub já está desperto
	if fases_ja_concluidas.size() > 0 or retorno_id != "":
		_primeiro_portal_despertado = true

	# Se for menina e o PlayerMuseu atual for o menino padrão, substitui pela cena feminina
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
			novo_player.z_index = 5
			novo_player.visible = pular_intro_museu
			novo_player.modulate.a = 1.0 if pular_intro_museu else 0.0
			add_child(novo_player)
			player = novo_player.find_child("CharacterBody2D", true, false) as CharacterBody2D
			if is_instance_valid(dialogo_layer):
				dialogo_layer.set("player_root", novo_player)
				dialogo_layer.set("player", player)
				if dialogo_layer.has_method("_definir_bloqueio_jogador"):
					dialogo_layer.call("_definir_bloqueio_jogador", not pular_intro_museu)

	if not is_instance_valid(player):
		player = find_child("CharacterBody2D", true, false) as CharacterBody2D

	# Restaura posição salva ao carregar um jogo do SaveManager
	if is_instance_valid(g) and bool(g.get("restaurar_posicao_salva")):
		var pos_salva: Vector2 = g.get("posicao_jogador_salva")
		g.set("restaurar_posicao_salva", false)
		_primeiro_portal_despertado = true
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

	if is_instance_valid(area_professora):
		area_professora.body_entered.connect(_on_professora_body_entered)
		area_professora.body_exited.connect(_on_professora_body_exited)

	if is_instance_valid(label_dica_interacao):
		label_dica_interacao.visible = false
		label_dica_interacao.text = "[ E ] Falar com Professora Sofia"

	# Atualiza estados visuais dos 7 quadros da galeria (Exposição / Bloqueado / Ativo / Concluído)
	_atualizar_progressao_quadros(false)

	# Retorno triunfal saindo da moldura do quadro após concluir a missão
	if is_instance_valid(g) and retorno_id != "":
		g.set("quadro_retorno_id", "")
		_executar_retorno_de_quadro(retorno_id)


func _on_guia_intro_fechado() -> void:
	if not _primeiro_portal_despertado:
		_mostrar_aviso_museu("Explore os quadros ou fale com a Professora Sofia [ E ] para iniciar a expedição!", 5.0)


func _executar_retorno_de_quadro(retorno_id: String) -> void:
	var nome_no: String = str(MAPA_QUADROS_RETORNO.get(retorno_id, "Quadro1_DragaoDoMar"))
	var quadro_ref: Node2D = find_child(nome_no, true, false) as Node2D
	var target_pos: Vector2 = quadro_ref.position if is_instance_valid(quadro_ref) else Vector2(1314, 422)
	var player_node: Node2D = player.get_parent() if is_instance_valid(player) and player.get_parent() is Node2D and player.get_parent() != self else player

	var fade_overlay: ColorRect = find_child("FadeTransicao", true, false) as ColorRect
	if is_instance_valid(fade_overlay):
		fade_overlay.visible = true
		fade_overlay.modulate.a = 1.0
		var tween_fade: Tween = create_tween()
		tween_fade.tween_property(fade_overlay, "modulate:a", 0.0, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tween_fade.tween_callback(func() -> void:
			if is_instance_valid(fade_overlay):
				fade_overlay.visible = false
		)

	if is_instance_valid(player_node):
		player_node.position = Vector2(target_pos.x, 480.0)
		player_node.visible = true
		player_node.modulate.a = 0.0
		var tween_saida: Tween = create_tween().set_parallel(true)
		tween_saida.tween_property(player_node, "modulate:a", 1.0, 0.65)
		tween_saida.tween_property(player_node, "position:y", 480.0, 0.65).from(target_pos.y - 25.0)
	_bloquear_player(false)

	var sfx: AudioStreamPlayer = AudioStreamPlayer.new()
	sfx.stream = SOM_PORTAL
	sfx.bus = &"efeitos"
	add_child(sfx)
	sfx.play()
	sfx.finished.connect(sfx.queue_free)

	# Se todos os 3 quadros principais foram concluídos:
	if _todos_quadros_portais_concluidos():
		if _todos_minigames_concluidos():
			# Concluiu tudo (3 quadros + 2 mini-games): dispara o Evento Final automaticamente!
			_bloquear_player(true)
			get_tree().create_timer(0.85).timeout.connect(_iniciar_evento_final)
			return
		else:
			# Ainda há mini-games disponíveis: deixa o jogador livre para jogar ou encerrar com a Professora Sofia!
			_mostrar_aviso_museu("★ Todos os 3 quadros principais concluídos! Você ainda pode jogar o Livro de Iracema e a Vitrine de Quixadá na ala leste, ou falar com a Professora Sofia [ E ] para encerrar a excursão!", 7.5)
			return

	# Reavalia os portais e anuncia o próximo quadro desbloqueado
	var proximo_portal: QuadroHistorico = _obter_portal_ativo_atual()
	if is_instance_valid(proximo_portal):
		_mostrar_aviso_museu("Obra concluída! Novo quadro iluminado na galeria: %s!" % proximo_portal.titulo_obra, 5.5)
	else:
		_mostrar_aviso_museu("Todas as obras da galeria foram concluídas! Fale com a Professora Sofia [ E ] para encerrar a excursão!", 6.0)


func _unhandled_input(event: InputEvent) -> void:
	if _cutscene_final_ativa:
		if is_instance_valid(painel_discurso_final) and painel_discurso_final.visible:
			if event.is_action_pressed("ui_accept") or event.is_action_pressed("jump") or _eh_tecla_interagir(event) or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
				_avancar_discurso_final()
				get_viewport().set_input_as_handled()
		return

	if _modal_aberto:
		if _eh_tecla_interagir(event) and bool(_dados_quadro_atual.get("portal_liberado", false)):
			_on_modal_entrar_portal_pressed()
			get_viewport().set_input_as_handled()
			return
		if event.is_action_pressed("ui_cancel"):
			fechar_modal_quadro()
			get_viewport().set_input_as_handled()
			return
		return

	if event.is_action_pressed("ui_cancel"):
		if is_instance_valid(options_menu):
			if options_menu.visible:
				_fechar_configuracoes()
			elif pode_interagir_no_museu():
				_abrir_configuracoes()
			get_viewport().set_input_as_handled()
			return

	if _jogador_proximo_professora and pode_interagir_no_museu():
		if _eh_tecla_interagir(event):
			_interagir_com_professora()
			get_viewport().set_input_as_handled()


func _eh_tecla_interagir(event: InputEvent) -> bool:
	if InputMap.has_action("interagir") and event.is_action_pressed("interagir"):
		return true
	if event is InputEventKey and event.is_pressed() and not event.is_echo():
		var k: InputEventKey = event as InputEventKey
		if k.keycode == KEY_E or k.physical_keycode == KEY_E:
			return true
	return false


func pode_interagir_no_museu() -> bool:
	if _modal_aberto or _em_transicao or _cutscene_final_ativa:
		return false
	if is_instance_valid(options_menu) and options_menu.visible:
		return false
	var inv: Node = get_node_or_null("/root/InventoryManager")
	if is_instance_valid(inv) and inv.has_method("esta_aberta") and bool(inv.call("esta_aberta")):
		return false
	if is_instance_valid(dialogo_layer):
		var painel_d: Control = dialogo_layer.get_node_or_null("PainelDialogo") as Control
		var painel_g: Control = dialogo_layer.get_node_or_null("PainelGuiaComoJogar") as Control
		if (is_instance_valid(painel_d) and painel_d.visible) or (is_instance_valid(painel_g) and painel_g.visible):
			return false
	return true


func _on_professora_body_entered(body: Node2D) -> void:
	if body == player or body.is_in_group("player") or body.name == "CharacterBody2D":
		_jogador_proximo_professora = true
		if is_instance_valid(label_dica_interacao) and pode_interagir_no_museu():
			label_dica_interacao.text = "[ E ] Falar com Professora Sofia"
			label_dica_interacao.visible = true


func _on_professora_body_exited(body: Node2D) -> void:
	if body == player or body.is_in_group("player") or body.name == "CharacterBody2D":
		_jogador_proximo_professora = false
		if is_instance_valid(label_dica_interacao):
			label_dica_interacao.visible = false


func _interagir_com_professora() -> void:
	if _todos_quadros_portais_concluidos():
		_iniciar_evento_final()
		return

	var acabou_de_despertar: bool = false
	if not _primeiro_portal_despertado:
		_despertar_primeiro_portal(false)
		acabou_de_despertar = true

	# Pequena animação de fala na Professora Sofia
	_definir_anim_professora("falar")
	get_tree().create_timer(2.0).timeout.connect(func() -> void:
		if not _cutscene_final_ativa:
			_definir_anim_professora("idle")
	)

	var nome_heroi: String = "estudante"
	var g: Node = get_node_or_null("/root/Global")
	if is_instance_valid(g):
		nome_heroi = str(g.nome_personagem)

	if acabou_de_despertar:
		_mostrar_aviso_museu("Professora Sofia: Olhe, %s! O quadro do Dragão do Mar começou a brilhar! Aproxime-se e aperte [ E ] para investigar." % nome_heroi, 5.5)
		return

	var portal_ativo: QuadroHistorico = _obter_portal_ativo_atual()
	if not is_instance_valid(portal_ativo):
		_iniciar_evento_final()
		return

	match portal_ativo.id_fase_portal:
		"fase_1":
			_mostrar_aviso_museu("Professora Sofia: O quadro do Dragão do Mar está iluminado logo ali! Aperte [ E ] nele para começar a jornada.", 5.0)
		"fase_2_cariri":
			_mostrar_aviso_museu("Professora Sofia: Ótimo trabalho! Siga pelo corredor até o quadro de Lampião e as Joias do Cariri — ele acabou de brilhar!", 5.0)
		"fase_3_patu":
			_mostrar_aviso_museu("Professora Sofia: O próximo quadro iluminado é O Segredo do Patu (1932). No fim da galeria também há dois puzzles interativos!", 5.0)
		_:
			_mostrar_aviso_museu("Professora Sofia: Siga até o quadro iluminado \"%s\" e aperte [ E ] para continuar." % portal_ativo.titulo_obra, 5.0)


func _despertar_primeiro_portal(notificar: bool = true) -> void:
	if _primeiro_portal_despertado:
		return
	_primeiro_portal_despertado = true
	_atualizar_progressao_quadros(notificar)


func _atualizar_progressao_quadros(notificar_novo: bool = false) -> void:
	var fases_concluidas: Array = []
	var g: Node = get_node_or_null("/root/Global")
	if is_instance_valid(g):
		var fc = g.get("fases_concluidas")
		if fc is Array:
			fases_concluidas = fc

	var quadros: Array[QuadroHistorico] = []
	for no in get_tree().get_nodes_in_group("quadros_museu"):
		if no is QuadroHistorico:
			quadros.append(no as QuadroHistorico)

	quadros.sort_custom(func(a: QuadroHistorico, b: QuadroHistorico) -> bool:
		return a.ordem_portal < b.ordem_portal
	)

	var proximo_portal_ja_definido: bool = false
	var portal_desbloqueado_agora: QuadroHistorico = null

	for q: QuadroHistorico in quadros:
		if not q.eh_portal:
			q.definir_estado_portal(QuadroHistorico.EstadoPortal.EXPOSICAO)
			continue

		if fases_concluidas.has(q.id_fase_portal):
			q.definir_estado_portal(QuadroHistorico.EstadoPortal.CONCLUIDO)
		elif _primeiro_portal_despertado and not proximo_portal_ja_definido:
			var estava_bloqueado: bool = q.estado_portal != QuadroHistorico.EstadoPortal.ATIVO
			q.definir_estado_portal(QuadroHistorico.EstadoPortal.ATIVO)
			proximo_portal_ja_definido = true
			if estava_bloqueado:
				portal_desbloqueado_agora = q
		else:
			q.definir_estado_portal(QuadroHistorico.EstadoPortal.BLOQUEADO)

	# Sincroniza os expositores de Mini-game / Puzzle (Iracema e Quixadá)
	for no_exp in get_tree().get_nodes_in_group("expositores_minigame"):
		if no_exp.has_method("definir_concluido"):
			var id_mini: String = str(no_exp.get("id_fase_minigame"))
			no_exp.call("definir_concluido", fases_concluidas.has(id_mini))

	if notificar_novo and is_instance_valid(portal_desbloqueado_agora):
		_mostrar_aviso_museu("Um novo quadro começou a brilhar na galeria: %s!" % portal_desbloqueado_agora.titulo_obra, 5.0)


func _obter_portal_ativo_atual() -> QuadroHistorico:
	for no in get_tree().get_nodes_in_group("quadros_museu"):
		if no is QuadroHistorico:
			var q: QuadroHistorico = no as QuadroHistorico
			if q.eh_portal and q.estado_portal == QuadroHistorico.EstadoPortal.ATIVO:
				return q
	return null


func _mostrar_aviso_museu(mensagem: String, duracao: float = 4.5) -> void:
	if not is_instance_valid(label_aviso_museu):
		return
	if is_instance_valid(_tween_aviso):
		_tween_aviso.kill()

	label_aviso_museu.text = mensagem
	label_aviso_museu.visible = true
	label_aviso_museu.modulate.a = 0.0

	_tween_aviso = create_tween()
	_tween_aviso.tween_property(label_aviso_museu, "modulate:a", 1.0, 0.25)
	_tween_aviso.tween_interval(duracao)
	_tween_aviso.tween_property(label_aviso_museu, "modulate:a", 0.0, 0.35)
	_tween_aviso.tween_callback(func() -> void:
		if is_instance_valid(label_aviso_museu):
			label_aviso_museu.visible = false
	)


func _on_modal_entrar_portal_pressed() -> void:
	if not bool(_dados_quadro_atual.get("portal_liberado", false)):
		return
	var cena_destino: String = str(_dados_quadro_atual.get("cena_destino", ""))
	var id_fase: String = str(_dados_quadro_atual.get("id_fase_portal", ""))
	var titulo_obra: String = str(_dados_quadro_atual.get("titulo", "Obra"))

	if cena_destino == "" or not ResourceLoader.exists(cena_destino):
		fechar_modal_quadro()
		if bool(_dados_quadro_atual.get("eh_minigame", false)):
			_mostrar_aviso_museu("O mini-game/puzzle \"%s\" está sendo preparado pela equipe. Em breve você poderá jogar por este expositor!" % titulo_obra, 5.0)
		else:
			_mostrar_aviso_museu("A fase \"%s\" ainda está em construção pela equipe. Em breve este portal poderá ser atravessado!" % titulo_obra, 5.0)
		return

	# Fecha o modal imediatamente e dispara a transição mágica do portal
	if is_instance_valid(modal_quadro):
		modal_quadro.visible = false
	_modal_aberto = false
	_entrar_no_quadro_portal(cena_destino, id_fase)


func _entrar_no_quadro_portal(cena_destino: String = CENA_FASE_1, id_fase_portal: String = "fase_1") -> void:
	if _em_transicao:
		return
	_em_transicao = true
	_bloquear_player(true)

	var g: Node = get_node_or_null("/root/Global")
	if is_instance_valid(g):
		g.set("fase_atual", id_fase_portal)
		g.set("cena_atual_path", cena_destino)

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
		get_tree().change_scene_to_file(cena_destino)
	)


func exibir_modal_quadro(dados: Dictionary) -> void:
	if not is_instance_valid(modal_quadro) or _modal_aberto or _em_transicao:
		return

	var eh_minigame: bool = bool(dados.get("eh_minigame", false))

	# Ao examinar qualquer obra pela primeira vez, desperta o primeiro quadro-portal do corredor
	var despertou_agora: bool = false
	if not _primeiro_portal_despertado:
		var eh_primeiro_portal: bool = (not eh_minigame) and bool(dados.get("eh_portal", false)) and int(dados.get("ordem_portal", 0)) == 1
		_despertar_primeiro_portal(not eh_primeiro_portal)
		despertou_agora = true
		if eh_primeiro_portal:
			dados["portal_liberado"] = true

	_dados_quadro_atual = dados.duplicate(true)
	_modal_aberto = true
	_bloquear_player(true)

	if is_instance_valid(label_dica_interacao):
		label_dica_interacao.visible = false

	if is_instance_valid(modal_titulo):
		modal_titulo.text = str(dados.get("titulo", "Obra Histórica"))
	if is_instance_valid(modal_autor):
		modal_autor.text = "%s • %s" % [str(dados.get("autor", "")), str(dados.get("ano", ""))]
	if is_instance_valid(modal_descricao):
		var texto_desc: String = str(dados.get("descricao", ""))
		if eh_minigame:
			if bool(dados.get("portal_concluido", false)):
				texto_desc += "\n\n★ Puzzle concluído! Você já desvendou este desafio, mas pode rejogar quando quiser."
			else:
				texto_desc += "\n\n✨ Estação interativa de Mini-game / Puzzle! Aperte [ E ] ou clique em 'Iniciar Puzzle' para jogar."
		elif bool(dados.get("eh_portal", false)):
			if bool(dados.get("portal_concluido", false)):
				texto_desc += "\n\n★ Missão concluída! Você já viveu esta história, mas pode revisitar o quadro quando quiser."
			elif bool(dados.get("portal_liberado", false)):
				texto_desc += "\n\n✨ Este quadro está irradiando uma luz misteriosa! Aperte [ E ] ou clique em 'Entrar no Quadro' para viajar no tempo."
			else:
				texto_desc += "\n\n[Portal selado: conclua os quadros anteriores da galeria para despertar esta viagem no tempo.]"
		modal_descricao.text = texto_desc

	if is_instance_valid(modal_textura):
		var tex: Texture2D = dados.get("textura_hd", null)
		if tex == null:
			tex = dados.get("textura", null)
		modal_textura.texture = tex

	# Configura botão de entrada no portal ou mini-game
	var portal_liberado: bool = bool(dados.get("portal_liberado", false))
	if is_instance_valid(modal_btn_entrar_portal):
		modal_btn_entrar_portal.visible = portal_liberado
		if portal_liberado:
			if eh_minigame:
				modal_btn_entrar_portal.text = "[ E ] Rejogar Puzzle" if bool(dados.get("portal_concluido", false)) else "[ E ] Iniciar Puzzle"
			else:
				modal_btn_entrar_portal.text = "[ E ] Revisitar Quadro" if bool(dados.get("portal_concluido", false)) else "[ E ] Entrar no Quadro"

	# Registra a descoberta da obra no Caderno da Mochila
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

	if portal_liberado and is_instance_valid(modal_btn_entrar_portal):
		modal_btn_entrar_portal.grab_focus()
	elif is_instance_valid(modal_btn_fechar):
		modal_btn_fechar.grab_focus()

	if despertou_agora and portal_liberado:
		_mostrar_aviso_museu("O quadro \"%s\" despertou com um brilho mágico!" % str(dados.get("titulo", "")), 4.0)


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
		_dados_quadro_atual.clear()
		_bloquear_player(false)
		if _jogador_proximo_professora and is_instance_valid(label_dica_interacao):
			label_dica_interacao.visible = true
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


# ==============================================================================
# ETAPA 5: CENA FINAL, REUNIÃO DA TURMA, DISCURSO COM O DIÁRIO E ENCERRAMENTO
# ==============================================================================

func _todos_quadros_portais_concluidos() -> bool:
	var g: Node = get_node_or_null("/root/Global")
	if not is_instance_valid(g):
		return false
	var fc: Variant = g.get("fases_concluidas")
	if not (fc is Array):
		return false
	var concluidas: Array = fc as Array

	var total_portais: int = 0
	for no in get_tree().get_nodes_in_group("quadros_museu"):
		if no is QuadroHistorico:
			var q: QuadroHistorico = no as QuadroHistorico
			if q.eh_portal:
				total_portais += 1
				if not concluidas.has(q.id_fase_portal):
					return false
	return total_portais > 0


func _todos_minigames_concluidos() -> bool:
	var g: Node = get_node_or_null("/root/Global")
	if not is_instance_valid(g):
		return false
	var fc: Variant = g.get("fases_concluidas")
	if not (fc is Array):
		return false
	var concluidas: Array = fc as Array
	var total_mini: int = 0
	for no_exp in get_tree().get_nodes_in_group("expositores_minigame"):
		total_mini += 1
		var id_mini: String = str(no_exp.get("id_fase_minigame"))
		if not concluidas.has(id_mini):
			return false
	return total_mini > 0


func _iniciar_evento_final() -> void:
	if _cutscene_final_ativa or _em_transicao:
		return
	_cutscene_final_ativa = true
	_bloquear_player(true)

	if is_instance_valid(label_dica_interacao):
		label_dica_interacao.visible = false
	if is_instance_valid(modal_quadro):
		modal_quadro.visible = false
		_modal_aberto = false
	if is_instance_valid(options_menu):
		options_menu.visible = false

	# 1. Todos os quadros da sala passam a brilhar suavemente em dourado
	for no in get_tree().get_nodes_in_group("quadros_museu"):
		if no.has_method("ativar_brilho_final"):
			no.call("ativar_brilho_final")

	if is_instance_valid(iluminacao_museu):
		var tween_luz: Tween = create_tween()
		tween_luz.tween_property(iluminacao_museu, "color", Color(1.02, 0.96, 0.85, 1.0), 1.4)

	_mostrar_aviso_museu("★ Todos os quadros da galeria brilham em harmonia!", 3.2)

	# 2. Professora Sofia e os alunos NPCs se aproximam do personagem do jogador
	_reunir_turma_e_professora()

	# 3. Após a reunião da turma, inicia o discurso emocionante com o Diário
	get_tree().create_timer(2.0).timeout.connect(_iniciar_discurso_final)


func _reunir_turma_e_professora() -> void:
	var centro_x: float = 1350.0
	if is_instance_valid(player):
		centro_x = clampf(player.global_position.x, 520.0, 4980.0)

	# Aproxima a Professora Sofia para ficar ao lado do jogador
	if is_instance_valid(professora_npc):
		var alvo_prof_x: float = clampf(centro_x - 135.0, 140.0, 5360.0)
		if abs(professora_npc.global_position.x - alvo_prof_x) > 540.0:
			professora_npc.global_position.x = clampf(alvo_prof_x - 420.0, 80.0, 5420.0)
		_definir_anim_professora("andando")
		var tween_prof: Tween = create_tween()
		tween_prof.tween_property(professora_npc, "global_position:x", alvo_prof_x, 1.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tween_prof.tween_callback(func() -> void:
			_definir_anim_professora("idle")
		)

	# Aproxima todos os alunos NPCs em semicírculo em volta do jogador
	var container_alunos: Node = find_child("EstudantesFigurantes", true, false)
	if is_instance_valid(container_alunos):
		var offsets: Array[float] = [-290.0, -210.0, 125.0, 205.0, 285.0, 365.0]
		var idx: int = 0
		for filho in container_alunos.get_children():
			if filho.has_method("iniciar_reuniao_final"):
				var off: float = offsets[idx % offsets.size()]
				var alvo_x: float = clampf(centro_x + off, 90.0, 5410.0)
				filho.call("iniciar_reuniao_final", alvo_x, centro_x)
				idx += 1


func _iniciar_discurso_final() -> void:
	var nome_heroi: String = "Bento"
	var g: Node = get_node_or_null("/root/Global")
	if is_instance_valid(g):
		nome_heroi = str(g.nome_personagem)

	_falas_finais = [
		{
			"falante": "Professora Sofia",
			"texto": "Nossa... olhem para a galeria inteira! Todos os quadros estão brilhando! %s, o que aconteceu aqui?" % nome_heroi,
			"diario": false,
			"professora": true,
			"reacao_turma": false,
		},
		{
			"falante": "%s (segurando o Diário)" % nome_heroi,
			"texto": "Professora... turma... eu vivi algo inesquecível dentro dessas obras — e registrei cada descoberta aqui neste diário.",
			"diario": true,
			"professora": false,
			"reacao_turma": false,
		},
		{
			"falante": "%s (segurando o Diário)" % nome_heroi,
			"texto": "Eu vi de perto a coragem do Dragão do Mar e dos jangadeiros no porto de Fortaleza, senti a força do sertão no Cariri e a solidariedade do nosso povo em Senador Pompeu.",
			"diario": true,
			"professora": false,
			"reacao_turma": false,
		},
		{
			"falante": "%s (segurando o Diário)" % nome_heroi,
			"texto": "Antes eu achava que museu era só um corredor silencioso com quadros antigos na parede... mas agora eu entendi.",
			"diario": true,
			"professora": false,
			"reacao_turma": false,
		},
		{
			"falante": "%s (segurando o Diário)" % nome_heroi,
			"texto": "A história e a cultura do Ceará não são apenas pinturas antigas: elas são a essência viva de quem nós somos, do nosso sotaque, da nossa coragem e do nosso futuro!",
			"diario": true,
			"professora": false,
			"reacao_turma": false,
		},
		{
			"falante": "Turma da Excursão",
			"texto": "Uau!! Que incrível! Mostra esse diário pra gente! A gente nunca mais vai olhar pra nossa história do mesmo jeito!",
			"diario": true,
			"professora": false,
			"reacao_turma": true,
		},
		{
			"falante": "Professora Sofia",
			"texto": "É exatamente isso que eu sempre sonhei que vocês sentissem, turma. Hoje vocês descobriram o verdadeiro brilho da nossa Terra da Luz!",
			"diario": true,
			"professora": true,
			"reacao_turma": false,
		},
	]

	_indice_fala_final = 0
	if is_instance_valid(painel_discurso_final):
		painel_discurso_final.visible = true
		painel_discurso_final.modulate.a = 0.0
		var tween: Tween = create_tween()
		tween.tween_property(painel_discurso_final, "modulate:a", 1.0, 0.35)

	_exibir_fala_final_atual()


func _exibir_fala_final_atual() -> void:
	if _indice_fala_final >= _falas_finais.size():
		_finalizar_para_creditos()
		return

	var bloco: Dictionary = _falas_finais[_indice_fala_final]
	var texto: String = str(bloco.get("texto", ""))
	var mostrar_diario: bool = bool(bloco.get("diario", false))
	var eh_professora: bool = bool(bloco.get("professora", false))
	var disparar_reacao: bool = bool(bloco.get("reacao_turma", false))

	if is_instance_valid(label_falante_final):
		label_falante_final.text = str(bloco.get("falante", ""))
	if is_instance_valid(icone_diario_discurso):
		icone_diario_discurso.visible = mostrar_diario
	if is_instance_valid(label_avancar_final):
		label_avancar_final.visible = false

	_exibir_diario_na_mao(mostrar_diario)
	_definir_anim_professora("falar" if eh_professora else "idle")

	if disparar_reacao:
		_disparar_reacoes_turma()

	if is_instance_valid(richtext_discurso_final):
		richtext_discurso_final.text = texto
		richtext_discurso_final.visible_characters = 0

	_digitando_final = true
	if is_instance_valid(_tween_texto_final):
		_tween_texto_final.kill()

	var duracao: float = float(texto.length()) * 0.032
	_tween_texto_final = create_tween()
	_tween_texto_final.tween_property(richtext_discurso_final, "visible_characters", texto.length(), duracao)
	_tween_texto_final.tween_callback(func() -> void:
		_digitando_final = false
		_definir_anim_professora("idle")
		if is_instance_valid(label_avancar_final):
			label_avancar_final.visible = true
	)


func _avancar_discurso_final() -> void:
	if _digitando_final:
		if is_instance_valid(_tween_texto_final):
			_tween_texto_final.kill()
		_digitando_final = false
		_definir_anim_professora("idle")
		if is_instance_valid(richtext_discurso_final):
			richtext_discurso_final.visible_characters = -1
		if is_instance_valid(label_avancar_final):
			label_avancar_final.visible = true
	else:
		_indice_fala_final += 1
		_exibir_fala_final_atual()


func _exibir_diario_na_mao(mostrar: bool) -> void:
	if not mostrar:
		if is_instance_valid(_sprite_diario_mao):
			_sprite_diario_mao.visible = false
		return

	if not is_instance_valid(_sprite_diario_mao) and is_instance_valid(player):
		_sprite_diario_mao = Sprite2D.new()
		_sprite_diario_mao.texture = TEX_DIARIO_MAO
		_sprite_diario_mao.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_sprite_diario_mao.scale = Vector2(1.4, 1.4)
		_sprite_diario_mao.position = Vector2(28, -4)
		_sprite_diario_mao.z_index = 18
		player.add_child(_sprite_diario_mao)

	if is_instance_valid(_sprite_diario_mao) and not _sprite_diario_mao.visible:
		_sprite_diario_mao.visible = true
		_sprite_diario_mao.modulate.a = 0.0
		var tween_d: Tween = create_tween().set_parallel(true)
		tween_d.tween_property(_sprite_diario_mao, "modulate:a", 1.0, 0.35)
		tween_d.tween_property(_sprite_diario_mao, "position:y", -14.0, 0.4).from(8.0).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _disparar_reacoes_turma() -> void:
	var reacoes: Array[String] = [
		"Que discurso lindo!!",
		"Quero ler esse diário!",
		"Museu é incrível mesmo!",
		"Orgulho de ser cearense!",
		"Nota 10 em História!",
		"Nossa cultura é viva!",
	]
	var container_alunos: Node = find_child("EstudantesFigurantes", true, false)
	if not is_instance_valid(container_alunos):
		return
	var idx: int = 0
	for filho in container_alunos.get_children():
		if filho.has_method("exibir_reacao_final"):
			var fala: String = reacoes[idx % reacoes.size()]
			var delay: float = float(idx) * 0.14
			get_tree().create_timer(delay).timeout.connect(func() -> void:
				if is_instance_valid(filho):
					filho.call("exibir_reacao_final", fala)
			)
			idx += 1


func _definir_anim_professora(anim: String) -> void:
	if not is_instance_valid(professora_npc):
		return
	var spr: AnimatedSprite2D = professora_npc.find_child("AnimatedSprite2D", true, false) as AnimatedSprite2D
	if not is_instance_valid(spr) or not is_instance_valid(spr.sprite_frames):
		return
	if spr.sprite_frames.has_animation(anim):
		spr.play(anim)
	elif anim == "andando" and spr.sprite_frames.has_animation("personagem andando"):
		spr.play("personagem andando")
	elif spr.sprite_frames.has_animation("idle"):
		spr.play("idle")


func _finalizar_para_creditos() -> void:
	if _em_transicao:
		return
	_em_transicao = true

	if is_instance_valid(painel_discurso_final):
		var tween_p: Tween = create_tween()
		tween_p.tween_property(painel_discurso_final, "modulate:a", 0.0, 0.35)
		tween_p.tween_callback(func() -> void:
			if is_instance_valid(painel_discurso_final):
				painel_discurso_final.visible = false
		)

	var fade_overlay: ColorRect = find_child("FadeTransicao", true, false) as ColorRect
	var tween_end: Tween = create_tween()
	tween_end.tween_interval(0.75)
	if is_instance_valid(fade_overlay):
		tween_end.tween_callback(func() -> void:
			fade_overlay.visible = true
			fade_overlay.modulate.a = 0.0
		)
		tween_end.tween_property(fade_overlay, "modulate:a", 1.0, 1.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tween_end.tween_callback(func() -> void:
		get_tree().change_scene_to_file(CENA_ENCERRAMENTO)
	)

