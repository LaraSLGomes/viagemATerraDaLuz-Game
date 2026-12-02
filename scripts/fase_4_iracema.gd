extends FaseTopDownBase
## Fase 4 (Side Quest 1): A Lenda de Iracema
## Ambiente Top-Down (Stardew Valley) nas matas cearenses, lagoa e clareira sagrada da Jurema.
## Baseado no STORYTELLING.pdf: ajudar Martim debilitado, desvendar enigmas na mata, coletar ingredientes raros e encontrar Iracema.

@onready var luz_clareira: PointLight2D = find_child("LuzClareiraJurema", true, false) as PointLight2D
var _tempo_brilho: float = 0.0
var _pocao_pronta: bool = false
var _minigame_aberto: bool = false

# Estado do minigame de preparar a Poção de Jurema (Arrastar + Girar Mouse)
var _layer_pocao: CanvasLayer
var _painel_pocao: Control
var _cuia_panel: PanelContainer
var _liquido_cuia: ColorRect
var _colher_visual: Label
var _label_status_pocao: Label
var _barra_preparo: ProgressBar
var _cards_ing: Dictionary = {} # String -> Control
var _ing_adicionados: Dictionary = {"flor": false, "mel": false, "agua": false}
var _arrastando_id: String = ""
var _icone_arrastando: TextureRect
var _mexendo_mouse: bool = false
var _ultimo_angulo_mouse: float = 0.0
var _angulo_acumulado: float = 0.0
const ANGULO_PARA_CONCLUIR: float = TAU * 2.5 # ~2.5 voltas completas com o mouse


func _ready() -> void:
	id_fase = "fase_4_iracema"
	quadro_retorno_id = "iracema"
	titulo_fase = "Lenda Cearense: A Mata de Iracema"
	subtitulo_objetivo = "Ingredientes da Bebida da Jurema"
	total_objetivos = 3
	ponto_seguro_stealth = Vector2(260, 720)
	texto_abertura_autor = "Diário Mágico • Matas Cearenses"
	falas_abertura = PackedStringArray([
		"Uma brisa perfumada envolve você: as matas verdes da lenda de Iracema, a virgem dos lábios de mel.",
		"Fale com o guerreiro Martim perto da entrada, colete os 3 ingredientes sagrados (Flor da Jurema, Mel Silvestre e Água da Lagoa) e leve-os até Iracema na clareira para preparar a poção juntos!"
	])
	super._ready()


func _process(delta: float) -> void:
	if is_instance_valid(luz_clareira):
		_tempo_brilho += delta
		luz_clareira.energy = 1.15 + sin(_tempo_brilho * 2.2) * 0.18


func _input(event: InputEvent) -> void:
	if not _minigame_aberto or _pocao_pronta:
		return

	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_ao_pressionar_mouse_pocao(mb.position)
			else:
				_ao_soltar_mouse_pocao(mb.position)
	elif event is InputEventMouseMotion:
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		if _arrastando_id != "" and is_instance_valid(_icone_arrastando):
			_icone_arrastando.global_position = mm.position - _icone_arrastando.size * 0.5
		elif _mexendo_mouse and _todos_ingredientes_na_cuia():
			_processar_giro_mouse(mm.position)


func _on_interativo_acionado(item: InterativoTopDown) -> void:
	if not is_instance_valid(item):
		return
	if item.id_interativo == "npc_iracema":
		if _pocao_pronta:
			iniciar_dialogo("Iracema", [
				"A Poção Sagrada da Jurema brilha com a luz das nossas matas! O Portal Dourado já está aberto para você retornar ao Museu."
			])
			return
		if _objetivos_concluidos >= total_objetivos:
			_abrir_minigame_pocao()
			return
	super._on_interativo_acionado(item)


func _verificar_conclusao_objetivos() -> void:
	if _objetivos_concluidos >= total_objetivos and not _pocao_pronta:
		_atualizar_hud()
		mostrar_aviso("★ Você reuniu os 3 ingredientes! Leve-os até Iracema na clareira [ E ] para preparar a Poção!", 5.2)


func _atualizar_hud() -> void:
	super._atualizar_hud()
	if not is_instance_valid(label_objetivo):
		return
	if _pocao_pronta:
		label_objetivo.text = "Poção de Jurema pronta! Volte ao Museu pelo Portal [ E ]"
	elif _objetivos_concluidos >= total_objetivos:
		label_objetivo.text = "Leve os ingredientes até Iracema na clareira [ E ] (3/3)"


# ==============================================================================
# MINIGAME INTERATIVO: ARRASTAR INGREDIENTES + GIRAR O MOUSE NA CUIA
# ==============================================================================

func _todos_ingredientes_na_cuia() -> bool:
	return bool(_ing_adicionados["flor"]) and bool(_ing_adicionados["mel"]) and bool(_ing_adicionados["agua"])


func _abrir_minigame_pocao() -> void:
	if _minigame_aberto:
		return
	_minigame_aberto = true
	_ing_adicionados = {"flor": false, "mel": false, "agua": false}
	_arrastando_id = ""
	_mexendo_mouse = false
	_angulo_acumulado = 0.0
	if is_instance_valid(player):
		player.bloqueado = true

	if not is_instance_valid(_layer_pocao):
		_construir_ui_pocao()

	for k: String in _cards_ing.keys():
		var c: Control = _cards_ing[k] as Control
		if is_instance_valid(c):
			c.modulate = Color.WHITE
	_painel_pocao.visible = true
	_atualizar_ui_pocao("Arraste os 3 ingredientes até a Cuia da Jurema!")


func _construir_ui_pocao() -> void:
	_layer_pocao = CanvasLayer.new()
	_layer_pocao.layer = 20
	add_child(_layer_pocao)

	_painel_pocao = ColorRect.new()
	_painel_pocao.set_anchors_preset(Control.PRESET_FULL_RECT)
	_painel_pocao.color = Color(0.04, 0.08, 0.06, 0.86)
	_layer_pocao.add_child(_painel_pocao)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_painel_pocao.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(580, 410)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.11, 0.14, 0.11, 0.96)
	sb.border_width_left = 3
	sb.border_width_top = 3
	sb.border_width_right = 3
	sb.border_width_bottom = 3
	sb.border_color = Color(0.86, 0.72, 0.36, 0.95)
	sb.corner_radius_top_left = 10
	sb.corner_radius_top_right = 10
	sb.corner_radius_bottom_right = 10
	sb.corner_radius_bottom_left = 10
	sb.content_margin_left = 20.0
	sb.content_margin_right = 20.0
	sb.content_margin_top = 16.0
	sb.content_margin_bottom = 16.0
	card.add_theme_stylebox_override("panel", sb)
	center.add_child(card)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	card.add_child(vbox)

	var titulo := Label.new()
	titulo.text = "Preparando a Poção de Jurema com Iracema"
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_override("font", FONTE_HUD_BASE)
	titulo.add_theme_font_size_override("font_size", 14)
	titulo.add_theme_color_override("font_color", Color(1.0, 0.9, 0.55, 1.0))
	vbox.add_child(titulo)

	# Cena visual: Iracema + Cuia/Caldeirão no centro
	var cena_box := HBoxContainer.new()
	cena_box.alignment = BoxContainer.ALIGNMENT_CENTER
	cena_box.add_theme_constant_override("separation", 28)
	vbox.add_child(cena_box)

	var tex_iracema := TextureRect.new()
	tex_iracema.texture = load("res://assets/fase4_iracema/npc_iracema.png") as Texture2D
	tex_iracema.custom_minimum_size = Vector2(78, 92)
	tex_iracema.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	cena_box.add_child(tex_iracema)

	_cuia_panel = PanelContainer.new()
	_cuia_panel.custom_minimum_size = Vector2(180, 110)
	var sb_cuia := StyleBoxFlat.new()
	sb_cuia.bg_color = Color(0.24, 0.14, 0.08, 1.0)
	sb_cuia.border_width_left = 4
	sb_cuia.border_width_top = 4
	sb_cuia.border_width_right = 4
	sb_cuia.border_width_bottom = 4
	sb_cuia.border_color = Color(0.62, 0.42, 0.22, 1.0)
	sb_cuia.corner_radius_bottom_left = 34
	sb_cuia.corner_radius_bottom_right = 34
	sb_cuia.content_margin_left = 10.0
	sb_cuia.content_margin_right = 10.0
	sb_cuia.content_margin_top = 12.0
	sb_cuia.content_margin_bottom = 12.0
	_cuia_panel.add_theme_stylebox_override("panel", sb_cuia)
	cena_box.add_child(_cuia_panel)

	_liquido_cuia = ColorRect.new()
	_liquido_cuia.color = Color(0.16, 0.14, 0.16, 0.7)
	_cuia_panel.add_child(_liquido_cuia)

	_colher_visual = Label.new()
	_colher_visual.text = "SOLTE AQUI"
	_colher_visual.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_colher_visual.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_colher_visual.add_theme_font_override("font", FONTE_HUD_BASE)
	_colher_visual.add_theme_font_size_override("font_size", 10)
	_colher_visual.add_theme_color_override("font_color", Color(1.0, 0.96, 0.8, 0.9))
	_cuia_panel.add_child(_colher_visual)

	_label_status_pocao = Label.new()
	_label_status_pocao.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label_status_pocao.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label_status_pocao.add_theme_font_override("font", FONTE_HUD_BASE)
	_label_status_pocao.add_theme_font_size_override("font_size", 11)
	_label_status_pocao.add_theme_color_override("font_color", Color(0.92, 0.96, 0.88, 1.0))
	vbox.add_child(_label_status_pocao)

	_barra_preparo = ProgressBar.new()
	_barra_preparo.min_value = 0.0
	_barra_preparo.max_value = 100.0
	_barra_preparo.value = 0.0
	_barra_preparo.custom_minimum_size = Vector2(460, 18)
	_barra_preparo.show_percentage = false
	vbox.add_child(_barra_preparo)

	# Bandeja com os 3 ingredientes arrastáveis
	var bandeja := HBoxContainer.new()
	bandeja.alignment = BoxContainer.ALIGNMENT_CENTER
	bandeja.add_theme_constant_override("separation", 16)
	vbox.add_child(bandeja)

	_cards_ing.clear()
	var itens_def: Array[Dictionary] = [
		{"id": "flor", "nome": "Flor da Jurema", "tex": "res://assets/fase4_iracema/flor_jurema.png"},
		{"id": "mel", "nome": "Mel Silvestre", "tex": "res://assets/fase4_iracema/mel_silvestre.png"},
		{"id": "agua", "nome": "Água Sagrada", "tex": "res://assets/fase4_iracema/agua_sagrada.png"},
	]
	for d: Dictionary in itens_def:
		var slot := PanelContainer.new()
		slot.custom_minimum_size = Vector2(148, 86)
		var sb_slot := StyleBoxFlat.new()
		sb_slot.bg_color = Color(0.16, 0.2, 0.16, 0.95)
		sb_slot.border_width_left = 2
		sb_slot.border_width_top = 2
		sb_slot.border_width_right = 2
		sb_slot.border_width_bottom = 2
		sb_slot.border_color = Color(0.75, 0.65, 0.35, 0.85)
		sb_slot.corner_radius_top_left = 6
		sb_slot.corner_radius_top_right = 6
		sb_slot.corner_radius_bottom_right = 6
		sb_slot.corner_radius_bottom_left = 6
		slot.add_theme_stylebox_override("panel", sb_slot)

		var vb := VBoxContainer.new()
		vb.alignment = BoxContainer.ALIGNMENT_CENTER
		slot.add_child(vb)

		var ic := TextureRect.new()
		ic.texture = load(String(d["tex"])) as Texture2D
		ic.custom_minimum_size = Vector2(44, 44)
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_child(ic)

		var lb := Label.new()
		lb.text = String(d["nome"])
		lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lb.add_theme_font_override("font", FONTE_HUD_BASE)
		lb.add_theme_font_size_override("font_size", 9)
		lb.add_theme_color_override("font_color", Color(1.0, 0.95, 0.8, 1.0))
		lb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_child(lb)

		slot.set_meta("tex_path", String(d["tex"]))
		bandeja.add_child(slot)
		_cards_ing[String(d["id"])] = slot

	# Ícone flutuante que segue o mouse durante o arraste
	_icone_arrastando = TextureRect.new()
	_icone_arrastando.custom_minimum_size = Vector2(56, 56)
	_icone_arrastando.size = Vector2(56, 56)
	_icone_arrastando.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icone_arrastando.visible = false
	_icone_arrastando.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer_pocao.add_child(_icone_arrastando)


func _ao_pressionar_mouse_pocao(pos: Vector2) -> void:
	# 1. Se ainda faltam ingredientes, verifica se clicou em algum card para arrastar
	if not _todos_ingredientes_na_cuia():
		for id_ing: String in _cards_ing.keys():
			if bool(_ing_adicionados[id_ing]):
				continue
			var slot: Control = _cards_ing[id_ing] as Control
			if is_instance_valid(slot) and slot.get_global_rect().has_point(pos):
				_arrastando_id = id_ing
				_icone_arrastando.texture = load(String(slot.get_meta("tex_path"))) as Texture2D
				_icone_arrastando.global_position = pos - _icone_arrastando.size * 0.5
				_icone_arrastando.visible = true
				_tocar_sfx_pocao(0.95)
				return
	else:
		# 2. Todos os 3 ingredientes já estão na cuia -> começar a girar o mouse sobre a cuia!
		if is_instance_valid(_cuia_panel) and _cuia_panel.get_global_rect().grow(30.0).has_point(pos):
			_mexendo_mouse = true
			var centro: Vector2 = _cuia_panel.get_global_rect().get_center()
			_ultimo_angulo_mouse = (pos - centro).angle()


func _ao_soltar_mouse_pocao(pos: Vector2) -> void:
	_mexendo_mouse = false
	if _arrastando_id == "":
		return
	var id_solto: String = _arrastando_id
	_arrastando_id = ""
	if is_instance_valid(_icone_arrastando):
		_icone_arrastando.visible = false

	if is_instance_valid(_cuia_panel) and _cuia_panel.get_global_rect().grow(24.0).has_point(pos):
		_ing_adicionados[id_solto] = true
		var slot: Control = _cards_ing.get(id_solto) as Control
		if is_instance_valid(slot):
			slot.modulate = Color(0.45, 0.45, 0.45, 0.5)
		_tocar_sfx_pocao(1.15)
		if _todos_ingredientes_na_cuia():
			_atualizar_ui_pocao("Todos os ingredientes na cuia! Segure o mouse sobre a cuia e GIRE em círculos para mexer!")
		else:
			_atualizar_ui_pocao("Ingrediente adicionado! Arraste os próximos até a cuia!")


func _processar_giro_mouse(pos: Vector2) -> void:
	if not is_instance_valid(_cuia_panel):
		return
	var centro: Vector2 = _cuia_panel.get_global_rect().get_center()
	if pos.distance_to(centro) < 8.0:
		return
	var ang: float = (pos - centro).angle()
	var delta_ang: float = absf(angle_difference(_ultimo_angulo_mouse, ang))
	_ultimo_angulo_mouse = ang
	if delta_ang > 0.01 and delta_ang < 1.2:
		_angulo_acumulado += delta_ang
		var pct_giro: float = clampf(_angulo_acumulado / ANGULO_PARA_CONCLUIR, 0.0, 1.0)
		_atualizar_ui_pocao("Girando a poção... %d%%" % int(pct_giro * 100.0))
		if pct_giro >= 1.0:
			_mexendo_mouse = false
			_atualizar_ui_pocao("★ Poção Sagrada da Jurema pronta! ★")
			_concluir_minigame_pocao()


func _atualizar_ui_pocao(msg: String) -> void:
	if is_instance_valid(_label_status_pocao):
		_label_status_pocao.text = msg
	var qtd: int = int(bool(_ing_adicionados["flor"])) + int(bool(_ing_adicionados["mel"])) + int(bool(_ing_adicionados["agua"]))
	var pct_giro: float = clampf(_angulo_acumulado / ANGULO_PARA_CONCLUIR, 0.0, 1.0)
	if is_instance_valid(_barra_preparo):
		_barra_preparo.value = float(qtd) * 20.0 + pct_giro * 40.0
	if is_instance_valid(_colher_visual):
		if _pocao_pronta or pct_giro >= 1.0:
			_colher_visual.text = "★ PRONTA! ★"
		elif qtd == 3:
			_colher_visual.text = "GIRE O MOUSE\nAQUI! (%d%%)" % int(pct_giro * 100.0)
		else:
			_colher_visual.text = "SOLTE AQUI\n(%d/3)" % qtd
	if is_instance_valid(_liquido_cuia):
		if pct_giro >= 1.0:
			_liquido_cuia.color = Color(0.45, 1.0, 0.72, 1.0)
		elif qtd == 3:
			_liquido_cuia.color = Color(0.35, 0.88, 0.65, 0.95)
		elif qtd == 2:
			_liquido_cuia.color = Color(0.88, 0.75, 0.25, 0.9)
		elif qtd == 1:
			_liquido_cuia.color = Color(0.28, 0.72, 0.36, 0.85)
		else:
			_liquido_cuia.color = Color(0.16, 0.14, 0.16, 0.7)


func _concluir_minigame_pocao() -> void:
	_pocao_pronta = true
	if is_instance_valid(_sfx_fase) and SOM_VITORIA != null:
		_sfx_fase.stream = SOM_VITORIA
		_sfx_fase.play()
	if is_instance_valid(portal_retorno):
		portal_retorno.desbloquear_portal()
	_atualizar_hud()
	get_tree().create_timer(1.1).timeout.connect(func() -> void:
		if is_instance_valid(_painel_pocao):
			_painel_pocao.visible = false
		_minigame_aberto = false
		if is_instance_valid(player):
			player.bloqueado = false
		iniciar_dialogo("Iracema", [
			"A Poção Sagrada da Jurema ficou perfeita! Com ela, Martim terá forças e a lenda do Ceará viverá para sempre!",
			"O Portal Dourado na clareira já está aberto — aperte [ E ] nele para voltar ao Museu!"
		])
	)


func _tocar_sfx_pocao(pitch: float) -> void:
	var s: AudioStream = load("res://audios/itens/pegar_item.ogg") as AudioStream
	if is_instance_valid(_sfx_fase) and s != null:
		_sfx_fase.stream = s
		_sfx_fase.pitch_scale = pitch
		_sfx_fase.play()
