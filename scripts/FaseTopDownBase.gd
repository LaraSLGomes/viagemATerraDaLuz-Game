extends Node2D
class_name FaseTopDownBase
## Controlador base reutilizável para as fases Top-Down estilo Stardew Valley (Fases 2, 3 e 4).
## Gerencia HUD histórica, objetivos, diálogos com efeito máquina de escrever, furtividade e portal de retorno ao Museu.

const CENA_MUSEU: String = "res://cenas/museu_fase.tscn"
const SOM_VITORIA: AudioStream = preload("res://audios/itens/puzzle_resolvido.ogg")
const SOM_PORTAL: AudioStream = preload("res://audios/personagem/portal_quadro.ogg")

@export var id_fase: String = "fase_2_cariri"
@export var quadro_retorno_id: String = "seca_1877"
@export var titulo_fase: String = "Fase Histórica"
@export var subtitulo_objetivo: String = "Explore o ambiente e cumpra os objetivos"
@export var total_objetivos: int = 3
@export var ponto_seguro_stealth: Vector2 = Vector2(240, 700)
@export var mensagem_alerta_stealth: String = "Você foi avistado! Esconda-se atrás das rochas e tente passar sem ser visto."
@export var texto_abertura_autor: String = "Diário Mágico"
@export var falas_abertura: PackedStringArray = PackedStringArray()
@export var usar_sistema_vidas_padrao: bool = true

const FONTE_HUD_BASE: FontFile = preload("res://assets/fonts/RevMiniPixel.ttf")

var _objetivos_concluidos: int = 0
var _dialogo_ativo: bool = false
var _aguardando_escolha: bool = false
var _falas_atuais: Array[String] = []
var _indice_fala: int = 0
var _digitando: bool = false
var _tween_texto: Tween
var _em_transicao: bool = false
var _documento_aberto: bool = false
var _sfx_fase: AudioStreamPlayer

var _max_vidas_base: int = 3
var _vidas_base: int = 3
var _derrota_base_ativa: bool = false
var _layer_vidas_base: CanvasLayer
var _label_vidas_base: Label
var _pips_vidas_base: Array[Panel] = []
var _painel_derrota_base: Control
var _label_titulo_derrota_base: Label
var _label_motivo_derrota_base: Label

@onready var player: PlayerTopDown = find_child("PlayerTopDown", true, false) as PlayerTopDown
@onready var options_menu: Control = find_child("options_menu", true, false) as Control
@onready var btn_config: Button = find_child("BotaoConfiguracoesHUD", true, false) as Button
@onready var label_titulo: Label = find_child("LabelTituloFase", true, false) as Label
@onready var label_objetivo: Label = find_child("LabelObjetivoHUD", true, false) as Label
@onready var label_nome_heroi: Label = find_child("LabelNomeHeroi", true, false) as Label
@onready var label_carregando: Label = find_child("LabelCarregandoHUD", true, false) as Label
@onready var label_aviso: Label = find_child("LabelAvisoCentral", true, false) as Label
@onready var fade_rect: ColorRect = find_child("FadeTransicao", true, false) as ColorRect

@onready var painel_dialogo: Control = find_child("PainelDialogo", true, false) as Control
@onready var label_autor: Label = find_child("LabelNomeNPC", true, false) as Label
@onready var rich_texto: RichTextLabel = find_child("RichTextLabelFala", true, false) as RichTextLabel
@onready var container_escolhas: VBoxContainer = find_child("ContainerEscolhasDialogo", true, false) as VBoxContainer
@onready var label_indicador_fala: Label = find_child("LabelIndicadorFala", true, false) as Label
@onready var modal_documento: Control = find_child("ModalInspecaoDocumento", true, false) as Control
@onready var label_titulo_doc: Label = find_child("LabelTituloDoc", true, false) as Label
@onready var rich_texto_doc: RichTextLabel = find_child("RichTextDoc", true, false) as RichTextLabel
@onready var btn_fechar_doc: Button = find_child("BotaoFecharDoc", true, false) as Button
@onready var portal_retorno: InterativoTopDown = find_child("PortalRetornoMuseu", true, false) as InterativoTopDown


func _ready() -> void:
	_sfx_fase = AudioStreamPlayer.new()
	_sfx_fase.bus = &"efeitos"
	add_child(_sfx_fase)

	# Garantir que a música ambiente toque continuamente em loop em todas as fases
	for filho: Node in get_children():
		if filho is AudioStreamPlayer and filho.name.begins_with("Musica"):
			var mp: AudioStreamPlayer = filho as AudioStreamPlayer
			if not mp.finished.is_connected(mp.play):
				mp.finished.connect(mp.play)
			if not mp.playing and mp.stream != null:
				mp.play()

	if is_instance_valid(btn_config):
		btn_config.pressed.connect(_abrir_configuracoes)

	if is_instance_valid(btn_fechar_doc):
		btn_fechar_doc.pressed.connect(fechar_documento)
	if is_instance_valid(modal_documento):
		modal_documento.visible = false

	if is_instance_valid(options_menu):
		options_menu.visible = false
		if not options_menu.exit_options_menu.is_connected(_fechar_configuracoes):
			options_menu.exit_options_menu.connect(_fechar_configuracoes)

	if is_instance_valid(painel_dialogo):
		painel_dialogo.visible = false

	if is_instance_valid(label_aviso):
		label_aviso.visible = false

	if is_instance_valid(label_titulo):
		label_titulo.text = titulo_fase

	# Nome do herói, cena atual e restauração de posição do SaveManager
	var nome_heroi: String = "Bento"
	var g: Node = get_node_or_null("/root/Global")
	if is_instance_valid(g):
		if "nome_personagem" in g:
			nome_heroi = str(g.nome_personagem)
		g.set("fase_atual", id_fase)
		g.set("cena_atual_path", scene_file_path)
		if bool(g.get("restaurar_posicao_salva")):
			var pos_salva: Vector2 = g.get("posicao_jogador_salva")
			g.set("restaurar_posicao_salva", false)
			if is_instance_valid(player):
				player.global_position = pos_salva
	if is_instance_valid(label_nome_heroi):
		label_nome_heroi.text = "Viajante: %s" % nome_heroi

	# Conectar todos os interativos top-down
	for item: Node in get_tree().get_nodes_in_group("interativo_topdown"):
		if item is InterativoTopDown:
			item.interagido.connect(_on_interativo_acionado)

	# Conectar patrulhas stealth
	for pat: Node in get_tree().get_nodes_in_group("patrulha_topdown"):
		if pat is PatrulhaTopDown:
			pat.jogador_detectado.connect(_on_jogador_detectado)

	_atualizar_hud()
	if usar_sistema_vidas_padrao:
		_criar_hud_vidas_padrao()

	# Fade-in cinematográfico
	if is_instance_valid(fade_rect):
		fade_rect.visible = true
		fade_rect.color = Color(0.06, 0.05, 0.04, 1.0)
		var tw: Tween = create_tween()
		tw.tween_property(fade_rect, "color:a", 0.0, 0.65)
		tw.tween_callback(func() -> void:
			fade_rect.visible = false
			if falas_abertura.size() > 0:
				var lista: Array[String] = []
				for f: String in falas_abertura:
					lista.append(f)
				iniciar_dialogo(texto_abertura_autor, lista)
		)


func _eh_tecla_interagir(event: InputEvent) -> bool:
	if InputMap.has_action("interagir") and event.is_action_pressed("interagir"):
		return true
	if event is InputEventKey and event.is_pressed() and not event.is_echo():
		var k: InputEventKey = event as InputEventKey
		if k.keycode == KEY_E or k.physical_keycode == KEY_E:
			return true
	return false


func _unhandled_input(event: InputEvent) -> void:
	if _derrota_base_ativa:
		if event is InputEventKey and event.is_pressed() and not event.is_echo():
			var k: InputEventKey = event as InputEventKey
			if k.keycode == KEY_R or k.physical_keycode == KEY_R or event.is_action_pressed("ui_accept"):
				_em_transicao = true
				get_viewport().set_input_as_handled()
				get_tree().reload_current_scene()
		return
	if _em_transicao:
		return

	var inv: Node = get_node_or_null("/root/InventoryManager")
	if is_instance_valid(inv) and inv.has_method("esta_aberta") and bool(inv.call("esta_aberta")):
		return

	if _documento_aberto:
		if event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel") or _eh_tecla_interagir(event):
			fechar_documento()
			get_viewport().set_input_as_handled()
		return

	if _dialogo_ativo:
		if _aguardando_escolha:
			return
		if event.is_action_pressed("ui_accept") or event.is_action_pressed("jump") or _eh_tecla_interagir(event) or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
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

	if is_instance_valid(options_menu) and options_menu.visible:
		return

	if _eh_tecla_interagir(event):
		for item: Node in get_tree().get_nodes_in_group("interativo_topdown"):
			if item is InterativoTopDown and item.tentar_interagir():
				if is_instance_valid(player):
					player.feedback_interacao()
				get_viewport().set_input_as_handled()
				return


func inspecionar_documento(titulo: String, conteudo: String) -> void:
	if not is_instance_valid(modal_documento):
		return
	_documento_aberto = true
	if is_instance_valid(player):
		player.bloqueado = true
	if is_instance_valid(label_titulo_doc):
		label_titulo_doc.text = titulo
	if is_instance_valid(rich_texto_doc):
		rich_texto_doc.text = conteudo
	modal_documento.visible = true
	if is_instance_valid(btn_fechar_doc):
		btn_fechar_doc.grab_focus()


func fechar_documento() -> void:
	if not _documento_aberto:
		return
	_documento_aberto = false
	if is_instance_valid(modal_documento):
		modal_documento.visible = false
	if is_instance_valid(player) and not _dialogo_ativo:
		player.bloqueado = false


func _on_interativo_acionado(item: InterativoTopDown) -> void:
	match item.tipo:
		"objetivo":
			_objetivos_concluidos += 1
			_registrar_item_na_mochila(item)
			_atualizar_hud()
			if item.texto_documento != "":
				inspecionar_documento(item.titulo_documento if item.titulo_documento != "" else item.nome_exibicao, item.texto_documento)
			elif item.falas_dialogo.size() > 0:
				var falas: Array[String] = []
				for s: String in item.falas_dialogo:
					falas.append(s)
				iniciar_dialogo(item.autor_dialogo if item.autor_dialogo != "" else item.nome_exibicao, falas)
			else:
				mostrar_aviso("+1 Fragmento coletado: %s (%d/%d) — guardado na Mochila [ F ]" % [item.nome_exibicao, _objetivos_concluidos, total_objetivos])
			_verificar_conclusao_objetivos()
		"npc", "pista":
			if item.texto_documento != "":
				inspecionar_documento(item.titulo_documento if item.titulo_documento != "" else item.nome_exibicao, item.texto_documento)
				return
			var fonte: PackedStringArray = item.falas_concluido if (_objetivos_concluidos >= total_objetivos and item.falas_concluido.size() > 0) else item.falas_dialogo
			if fonte.size() > 0:
				var falas: Array[String] = []
				for s: String in fonte:
					falas.append(s)
				iniciar_dialogo(item.autor_dialogo if item.autor_dialogo != "" else item.nome_exibicao, falas)
		"portal":
			_retornar_ao_museu()


func _registrar_item_na_mochila(item: InterativoTopDown) -> void:
	var inv: Node = get_node_or_null("/root/InventoryManager")
	if not is_instance_valid(inv):
		var script_inv: Script = load("res://scripts/InventoryManager.gd") as Script
		if script_inv != null:
			inv = script_inv.new()
			inv.name = "InventoryManager"
			get_tree().root.add_child(inv)
	if is_instance_valid(inv) and inv.has_method("adicionar_item"):
		var icone_path: String = "res://assets/ui_mochila/fragmento_historia.png"
		if item.textura != null and item.textura.resource_path != "":
			icone_path = item.textura.resource_path
		var desc: String = item.falas_dialogo[0] if item.falas_dialogo.size() > 0 else ("Item histórico encontrado em %s." % titulo_fase)
		inv.call("adicionar_item", "%s_%s" % [id_fase, item.id_interativo], item.nome_exibicao, desc, titulo_fase, icone_path, 1)


func _verificar_conclusao_objetivos() -> void:
	if _objetivos_concluidos >= total_objetivos:
		if is_instance_valid(portal_retorno):
			portal_retorno.desbloquear_portal()
		if is_instance_valid(_sfx_fase):
			_sfx_fase.stream = SOM_VITORIA
			_sfx_fase.play()
		mostrar_aviso("Todos os objetivos cumpridos! Siga até o Portal Dourado e aperte [ E ] para voltar ao Museu!", 4.5)


func _on_jogador_detectado(_patrulha: PatrulhaTopDown) -> void:
	if _em_transicao or _dialogo_ativo or _derrota_base_ativa:
		return
	if usar_sistema_vidas_padrao:
		perder_vida_base(
			mensagem_alerta_stealth,
			"CAPTURADO!",
			mensagem_alerta_stealth
		)
		if _derrota_base_ativa:
			return
	if is_instance_valid(player):
		player.aplicar_tremor_camera(6.0, 0.3)
		player.bloqueado = true
		var tw: Tween = create_tween()
		tw.tween_property(player, "modulate", Color(1.0, 0.45, 0.45, 1.0), 0.15)
		tw.tween_property(player, "modulate", Color.WHITE, 0.2)
		tw.tween_callback(func() -> void:
			if not _derrota_base_ativa and is_instance_valid(player):
				player.global_position = ponto_seguro_stealth
				player.bloqueado = false
		)
	if not usar_sistema_vidas_padrao:
		mostrar_aviso(mensagem_alerta_stealth, 3.6)


func _atualizar_hud() -> void:
	if is_instance_valid(label_objetivo):
		if _objetivos_concluidos >= total_objetivos:
			label_objetivo.text = "Portal Liberado! Retorne ao Museu com [ E ] (%d/%d)" % [_objetivos_concluidos, total_objetivos]
		else:
			label_objetivo.text = "%s (%d/%d) • Colete com [ E ]" % [subtitulo_objetivo, _objetivos_concluidos, total_objetivos]


func mostrar_aviso(texto: String, duracao: float = 3.0) -> void:
	if not is_instance_valid(label_aviso):
		return
	label_aviso.text = texto
	label_aviso.visible = true
	label_aviso.modulate.a = 0.0
	var tw: Tween = create_tween()
	tw.tween_property(label_aviso, "modulate:a", 1.0, 0.2)
	tw.tween_interval(duracao)
	tw.tween_property(label_aviso, "modulate:a", 0.0, 0.35)
	tw.tween_callback(func() -> void: label_aviso.visible = false)


func iniciar_dialogo(autor: String, falas: Array[String]) -> void:
	if not is_instance_valid(painel_dialogo) or falas.is_empty():
		return
	_limpar_escolhas()
	_aguardando_escolha = false
	_dialogo_ativo = true
	_falas_atuais = falas
	_indice_fala = 0
	if is_instance_valid(player):
		player.bloqueado = true
	if is_instance_valid(label_autor):
		label_autor.text = autor
	if is_instance_valid(label_indicador_fala):
		label_indicador_fala.visible = true
	painel_dialogo.visible = true
	_mostrar_fala_atual()


func exibir_escolhas_dialogo(autor: String, texto: String, opcoes: Array[Dictionary]) -> void:
	if not is_instance_valid(painel_dialogo):
		return
	_limpar_escolhas()
	_dialogo_ativo = true
	_aguardando_escolha = true
	if is_instance_valid(player):
		player.bloqueado = true
	if is_instance_valid(label_autor):
		label_autor.text = autor
	if is_instance_valid(label_indicador_fala):
		label_indicador_fala.visible = false
	painel_dialogo.visible = true

	if is_instance_valid(rich_texto):
		rich_texto.text = texto
		rich_texto.visible_ratio = 0.0
		if is_instance_valid(_tween_texto):
			_tween_texto.kill()
		_tween_texto = create_tween()
		_tween_texto.tween_property(rich_texto, "visible_ratio", 1.0, maxf(0.35, float(texto.length()) * 0.018))
		_tween_texto.tween_callback(func() -> void:
			_montar_botoes_escolha(opcoes)
		)
	else:
		_montar_botoes_escolha(opcoes)


func _montar_botoes_escolha(opcoes: Array[Dictionary]) -> void:
	if not is_instance_valid(container_escolhas):
		return
	_limpar_escolhas()
	container_escolhas.visible = true

	var fonte_btn: Font = load("res://assets/fonts/RevMiniPixel.ttf") as Font
	var primeiro_btn: Button = null
	for op: Dictionary in opcoes:
		var btn: Button = Button.new()
		btn.text = "▶  " + str(op.get("texto", "Continuar"))
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		if fonte_btn != null:
			btn.add_theme_font_override("font", fonte_btn)
		btn.add_theme_font_size_override("font_size", 14)
		btn.add_theme_color_override("font_color", Color(1.0, 0.94, 0.72, 1.0))
		btn.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 0.92, 1.0))

		var sb_n: StyleBoxFlat = StyleBoxFlat.new()
		sb_n.bg_color = Color(0.20, 0.14, 0.09, 0.95)
		sb_n.set_border_width_all(2)
		sb_n.border_color = Color(0.92, 0.78, 0.42, 1.0)
		sb_n.set_corner_radius_all(6)
		sb_n.content_margin_left = 14.0
		sb_n.content_margin_right = 14.0
		sb_n.content_margin_top = 6.0
		sb_n.content_margin_bottom = 6.0
		btn.add_theme_stylebox_override("normal", sb_n)

		var sb_h: StyleBoxFlat = sb_n.duplicate() as StyleBoxFlat
		sb_h.bg_color = Color(0.32, 0.22, 0.12, 1.0)
		sb_h.border_color = Color(1.0, 0.92, 0.58, 1.0)
		btn.add_theme_stylebox_override("hover", sb_h)
		btn.add_theme_stylebox_override("focus", sb_h)

		var cb: Variant = op.get("callback", null)
		btn.pressed.connect(func() -> void:
			_limpar_escolhas()
			_aguardando_escolha = false
			if cb is Callable and (cb as Callable).is_valid():
				(cb as Callable).call()
			else:
				_encerrar_dialogo()
		)
		container_escolhas.add_child(btn)
		if primeiro_btn == null:
			primeiro_btn = btn

	if is_instance_valid(primeiro_btn):
		primeiro_btn.grab_focus()


func _limpar_escolhas() -> void:
	if is_instance_valid(container_escolhas):
		for c in container_escolhas.get_children():
			c.queue_free()
		container_escolhas.visible = false


func atualizar_item_carregado(texto_item: String) -> void:
	if not is_instance_valid(label_carregando):
		return
	if texto_item == "":
		label_carregando.visible = false
	else:
		label_carregando.text = "Carregando: %s" % texto_item
		label_carregando.visible = true


func concluir_objetivo_personalizado(id_item: String, nome_item: String, desc_item: String, icone_path: String = "") -> void:
	_objetivos_concluidos = mini(total_objetivos, _objetivos_concluidos + 1)
	var inv: Node = get_node_or_null("/root/InventoryManager")
	if is_instance_valid(inv) and inv.has_method("adicionar_item"):
		var ic: String = icone_path if icone_path != "" else "res://assets/ui_mochila/fragmento_historia.png"
		inv.call("adicionar_item", "%s_%s" % [id_fase, id_item], nome_item, desc_item, titulo_fase, ic, 1)
	_atualizar_hud()
	_verificar_conclusao_objetivos()


func _mostrar_fala_atual() -> void:
	if _indice_fala >= _falas_atuais.size():
		_encerrar_dialogo()
		return
	if is_instance_valid(rich_texto):
		var texto: String = _falas_atuais[_indice_fala]
		rich_texto.text = texto
		rich_texto.visible_ratio = 0.0
		_digitando = true
		if is_instance_valid(_tween_texto):
			_tween_texto.kill()
		_tween_texto = create_tween()
		_tween_texto.tween_property(rich_texto, "visible_ratio", 1.0, maxf(0.45, float(texto.length()) * 0.022))
		_tween_texto.tween_callback(func() -> void: _digitando = false)


func _avancar_dialogo() -> void:
	if _digitando:
		if is_instance_valid(_tween_texto):
			_tween_texto.kill()
		if is_instance_valid(rich_texto):
			rich_texto.visible_ratio = 1.0
		_digitando = false
	else:
		_indice_fala += 1
		_mostrar_fala_atual()


func _encerrar_dialogo() -> void:
	_limpar_escolhas()
	_aguardando_escolha = false
	_dialogo_ativo = false
	if is_instance_valid(painel_dialogo):
		painel_dialogo.visible = false
	if is_instance_valid(player):
		player.bloqueado = false


func _retornar_ao_museu() -> void:
	_em_transicao = true
	if is_instance_valid(player):
		player.bloqueado = true
	if is_instance_valid(_sfx_fase):
		_sfx_fase.stream = SOM_PORTAL
		_sfx_fase.play()

	var g: Node = get_node_or_null("/root/Global")
	if is_instance_valid(g):
		g.set("quadro_retorno_id", quadro_retorno_id)
		g.set("intro_museu_concluida", true)
		var lista_typed: Array[String] = []
		var concluidas: Variant = g.get("fases_concluidas")
		if concluidas is Array:
			for f in concluidas:
				var fs: String = str(f)
				if not lista_typed.has(fs):
					lista_typed.append(fs)
		if not lista_typed.has(id_fase):
			lista_typed.append(id_fase)
		g.set("fases_concluidas", lista_typed)

	var inv: Node = get_node_or_null("/root/InventoryManager")
	if is_instance_valid(inv) and inv.has_method("sincronizar_fases_concluidas_no_diario"):
		inv.call("sincronizar_fases_concluidas_no_diario")

	if is_instance_valid(fade_rect):
		fade_rect.visible = true
		fade_rect.color = Color(0.04, 0.03, 0.05, 0.0)
		var tw: Tween = create_tween()
		tw.tween_property(fade_rect, "color:a", 1.0, 0.65)
		tw.tween_callback(func() -> void: get_tree().change_scene_to_file(CENA_MUSEU))
	else:
		get_tree().change_scene_to_file(CENA_MUSEU)


func _abrir_configuracoes() -> void:
	if is_instance_valid(options_menu):
		options_menu.visible = true
		if is_instance_valid(player):
			player.bloqueado = true


func _fechar_configuracoes() -> void:
	if is_instance_valid(options_menu):
		options_menu.visible = false
		if is_instance_valid(player) and not _dialogo_ativo and not _derrota_base_ativa:
			player.bloqueado = false


# ==============================================================================
# SISTEMA PADRÃO DE 3 VIDAS E GAME OVER (TODAS AS FASES TOP-DOWN)
# ==============================================================================

func _criar_hud_vidas_padrao() -> void:
	_layer_vidas_base = CanvasLayer.new()
	_layer_vidas_base.layer = 16
	add_child(_layer_vidas_base)

	var painel := PanelContainer.new()
	painel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	painel.offset_left = -210.0
	painel.offset_top = 74.0
	painel.offset_right = -18.0
	painel.offset_bottom = 114.0
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.11, 0.08, 0.06, 0.88)
	sb.border_width_left = 2
	sb.border_width_top = 2
	sb.border_width_right = 2
	sb.border_width_bottom = 2
	sb.border_color = Color(0.84, 0.67, 0.36, 0.9)
	sb.corner_radius_top_left = 7
	sb.corner_radius_top_right = 7
	sb.corner_radius_bottom_right = 7
	sb.corner_radius_bottom_left = 7
	sb.content_margin_left = 10.0
	sb.content_margin_right = 10.0
	sb.content_margin_top = 6.0
	sb.content_margin_bottom = 6.0
	painel.add_theme_stylebox_override("panel", sb)
	_layer_vidas_base.add_child(painel)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 6)
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	painel.add_child(hbox)

	_label_vidas_base = Label.new()
	_label_vidas_base.text = "VIDAS: 3/3"
	_label_vidas_base.add_theme_font_override("font", FONTE_HUD_BASE)
	_label_vidas_base.add_theme_font_size_override("font_size", 11)
	_label_vidas_base.add_theme_color_override("font_color", Color(1.0, 0.93, 0.78, 1.0))
	hbox.add_child(_label_vidas_base)

	_pips_vidas_base.clear()
	for i: int in range(_max_vidas_base):
		var pip := Panel.new()
		pip.custom_minimum_size = Vector2(14, 14)
		hbox.add_child(pip)
		_pips_vidas_base.append(pip)

	# Painel de Derrota (Game Over)
	_painel_derrota_base = ColorRect.new()
	_painel_derrota_base.set_anchors_preset(Control.PRESET_FULL_RECT)
	_painel_derrota_base.color = Color(0.06, 0.03, 0.03, 0.84)
	_painel_derrota_base.visible = false
	_layer_vidas_base.add_child(_painel_derrota_base)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_painel_derrota_base.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(460, 230)
	var sb_card := sb.duplicate() as StyleBoxFlat
	sb_card.border_color = Color(0.92, 0.35, 0.28, 0.95)
	sb_card.content_margin_left = 22.0
	sb_card.content_margin_right = 22.0
	sb_card.content_margin_top = 18.0
	sb_card.content_margin_bottom = 18.0
	card.add_theme_stylebox_override("panel", sb_card)
	center.add_child(card)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	card.add_child(vbox)

	_label_titulo_derrota_base = Label.new()
	_label_titulo_derrota_base.text = "VOCÊ FOI DERROTADO!"
	_label_titulo_derrota_base.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label_titulo_derrota_base.add_theme_font_override("font", FONTE_HUD_BASE)
	_label_titulo_derrota_base.add_theme_font_size_override("font_size", 18)
	_label_titulo_derrota_base.add_theme_color_override("font_color", Color(1.0, 0.42, 0.34, 1.0))
	vbox.add_child(_label_titulo_derrota_base)

	_label_motivo_derrota_base = Label.new()
	_label_motivo_derrota_base.text = "Suas vidas acabaram! Tente novamente."
	_label_motivo_derrota_base.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label_motivo_derrota_base.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label_motivo_derrota_base.add_theme_font_override("font", FONTE_HUD_BASE)
	_label_motivo_derrota_base.add_theme_font_size_override("font_size", 11)
	_label_motivo_derrota_base.add_theme_color_override("font_color", Color(0.95, 0.9, 0.82, 1.0))
	vbox.add_child(_label_motivo_derrota_base)

	var botoes := HBoxContainer.new()
	botoes.alignment = BoxContainer.ALIGNMENT_CENTER
	botoes.add_theme_constant_override("separation", 14)
	vbox.add_child(botoes)

	var btn_retry := Button.new()
	btn_retry.text = "Tentar Novamente [R]"
	btn_retry.add_theme_font_override("font", FONTE_HUD_BASE)
	btn_retry.add_theme_font_size_override("font_size", 11)
	btn_retry.pressed.connect(func() -> void:
		_em_transicao = true
		get_tree().reload_current_scene()
	)
	botoes.add_child(btn_retry)

	var btn_museu := Button.new()
	btn_museu.text = "Voltar ao Museu"
	btn_museu.add_theme_font_override("font", FONTE_HUD_BASE)
	btn_museu.add_theme_font_size_override("font_size", 11)
	btn_museu.pressed.connect(func() -> void:
		_em_transicao = true
		get_tree().change_scene_to_file(CENA_MUSEU)
	)
	botoes.add_child(btn_museu)

	_atualizar_hud_vidas_base()


func _atualizar_hud_vidas_base() -> void:
	if is_instance_valid(_label_vidas_base):
		_label_vidas_base.text = "VIDAS: %d/%d" % [_vidas_base, _max_vidas_base]
	for i: int in range(_pips_vidas_base.size()):
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.92, 0.25, 0.22, 1.0) if i < _vidas_base else Color(0.24, 0.16, 0.15, 0.75)
		sb.border_width_left = 1
		sb.border_width_top = 1
		sb.border_width_right = 1
		sb.border_width_bottom = 1
		sb.border_color = Color(1.0, 0.85, 0.55, 0.85)
		sb.corner_radius_top_left = 3
		sb.corner_radius_top_right = 3
		sb.corner_radius_bottom_right = 3
		sb.corner_radius_bottom_left = 3
		_pips_vidas_base[i].add_theme_stylebox_override("panel", sb)


func perder_vida_base(motivo_aviso: String, titulo_derrota: String = "VOCÊ FOI DERROTADO!", motivo_derrota: String = "Suas vidas acabaram! Tente novamente com cuidado.") -> void:
	if not usar_sistema_vidas_padrao or _derrota_base_ativa or _em_transicao:
		return
	_vidas_base = maxi(0, _vidas_base - 1)
	_atualizar_hud_vidas_base()
	if _vidas_base <= 0:
		_acionar_derrota_base(titulo_derrota, motivo_derrota)
	else:
		mostrar_aviso("%s (Vidas: %d/%d)" % [motivo_aviso, _vidas_base, _max_vidas_base], 3.4)


func restaurar_vidas_base() -> void:
	_vidas_base = _max_vidas_base
	_atualizar_hud_vidas_base()


func _acionar_derrota_base(titulo: String, motivo: String) -> void:
	if _derrota_base_ativa or _em_transicao:
		return
	_derrota_base_ativa = true
	if is_instance_valid(player):
		player.bloqueado = true
		player.modulate = Color(1.0, 0.4, 0.4, 1.0)
	if is_instance_valid(_label_titulo_derrota_base):
		_label_titulo_derrota_base.text = titulo
	if is_instance_valid(_label_motivo_derrota_base):
		_label_motivo_derrota_base.text = motivo
	if is_instance_valid(_painel_derrota_base):
		_painel_derrota_base.visible = true
		_painel_derrota_base.modulate.a = 0.0
		var tw: Tween = create_tween()
		tw.tween_property(_painel_derrota_base, "modulate:a", 1.0, 0.3)
