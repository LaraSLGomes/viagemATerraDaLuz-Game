extends FaseTopDownBase
## Fase 4 (Side Quest 1): A Lenda de Iracema
## Ambiente Top-Down (Stardew Valley) nas matas cearenses, lagoa e clareira sagrada da Jurema.
## Baseado no STORYTELLING.pdf: ajudar Martim debilitado, desvendar enigmas na mata, coletar ingredientes raros e encontrar Iracema.

@onready var luz_clareira: PointLight2D = find_child("LuzClareiraJurema", true, false) as PointLight2D
var _tempo_brilho: float = 0.0
var _pocao_pronta: bool = false
var _minigame_aberto: bool = false

# Estado do minigame de preparar a Poção de Jurema
var _layer_pocao: CanvasLayer
var _painel_pocao: Control
var _liquido_cuia: ColorRect
var _label_status_pocao: Label
var _barra_preparo: ProgressBar
var _btn_flor: Button
var _btn_mel: Button
var _btn_agua: Button
var _btn_mexer: Button
var _ing_flor: bool = false
var _ing_mel: bool = false
var _ing_agua: bool = false
var _mexidas: int = 0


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
# MINIGAME INTERATIVO: PREPARAR A POÇÃO DE JUREMA COM IRACEMA
# ==============================================================================

func _abrir_minigame_pocao() -> void:
	if _minigame_aberto:
		return
	_minigame_aberto = true
	_ing_flor = false
	_ing_mel = false
	_ing_agua = false
	_mexidas = 0
	if is_instance_valid(player):
		player.bloqueado = true

	if not is_instance_valid(_layer_pocao):
		_construir_ui_pocao()

	_painel_pocao.visible = true
	_atualizar_ui_pocao("Adicione os 3 ingredientes na cuia com Iracema!")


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
	card.custom_minimum_size = Vector2(560, 390)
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
	vbox.add_theme_constant_override("separation", 12)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	card.add_child(vbox)

	var titulo := Label.new()
	titulo.text = "Preparando a Poção de Jurema com Iracema"
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_override("font", FONTE_HUD_BASE)
	titulo.add_theme_font_size_override("font_size", 14)
	titulo.add_theme_color_override("font_color", Color(1.0, 0.9, 0.55, 1.0))
	vbox.add_child(titulo)

	# Cena visual: Iracema + Cuia da Poção no centro
	var cena_box := HBoxContainer.new()
	cena_box.alignment = BoxContainer.ALIGNMENT_CENTER
	cena_box.add_theme_constant_override("separation", 24)
	vbox.add_child(cena_box)

	var tex_iracema := TextureRect.new()
	tex_iracema.texture = load("res://assets/fase4_iracema/npc_iracema.png") as Texture2D
	tex_iracema.custom_minimum_size = Vector2(72, 84)
	tex_iracema.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	cena_box.add_child(tex_iracema)

	# Cuia sagrada com líquido que muda de cor
	var cuia_panel := PanelContainer.new()
	cuia_panel.custom_minimum_size = Vector2(140, 88)
	var sb_cuia := StyleBoxFlat.new()
	sb_cuia.bg_color = Color(0.24, 0.14, 0.08, 1.0)
	sb_cuia.border_width_left = 3
	sb_cuia.border_width_top = 3
	sb_cuia.border_width_right = 3
	sb_cuia.border_width_bottom = 3
	sb_cuia.border_color = Color(0.55, 0.36, 0.2, 1.0)
	sb_cuia.corner_radius_bottom_left = 26
	sb_cuia.corner_radius_bottom_right = 26
	sb_cuia.content_margin_left = 10.0
	sb_cuia.content_margin_right = 10.0
	sb_cuia.content_margin_top = 12.0
	sb_cuia.content_margin_bottom = 12.0
	cuia_panel.add_theme_stylebox_override("panel", sb_cuia)
	cena_box.add_child(cuia_panel)

	_liquido_cuia = ColorRect.new()
	_liquido_cuia.color = Color(0.16, 0.14, 0.16, 0.7)
	cuia_panel.add_child(_liquido_cuia)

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
	_barra_preparo.custom_minimum_size = Vector2(440, 18)
	_barra_preparo.show_percentage = false
	vbox.add_child(_barra_preparo)

	# Botões dos 3 ingredientes
	var botoes_ing := HBoxContainer.new()
	botoes_ing.alignment = BoxContainer.ALIGNMENT_CENTER
	botoes_ing.add_theme_constant_override("separation", 10)
	vbox.add_child(botoes_ing)

	_btn_flor = _criar_botao_ingrediente("Flor da Jurema", "res://assets/fase4_iracema/flor_jurema.png", func() -> void:
		_ing_flor = true
		_btn_flor.disabled = true
		_tocar_sfx_pocao(1.05)
		_atualizar_ui_pocao("Flor da Jurema adicionada! O aroma toma conta da clareira...")
	)
	botoes_ing.add_child(_btn_flor)

	_btn_mel = _criar_botao_ingrediente("Mel Silvestre", "res://assets/fase4_iracema/mel_silvestre.png", func() -> void:
		_ing_mel = true
		_btn_mel.disabled = true
		_tocar_sfx_pocao(1.15)
		_atualizar_ui_pocao("Mel Silvestre dourado misturado na cuia!")
	)
	botoes_ing.add_child(_btn_mel)

	_btn_agua = _criar_botao_ingrediente("Água Sagrada", "res://assets/fase4_iracema/agua_sagrada.png", func() -> void:
		_ing_agua = true
		_btn_agua.disabled = true
		_tocar_sfx_pocao(1.22)
		_atualizar_ui_pocao("Água Sagrada da Lagoa despejada!")
	)
	botoes_ing.add_child(_btn_agua)

	# Botão de mexer a poção
	_btn_mexer = Button.new()
	_btn_mexer.text = "Mexer a Poção! (0/3)"
	_btn_mexer.disabled = true
	_btn_mexer.custom_minimum_size = Vector2(240, 38)
	_btn_mexer.add_theme_font_override("font", FONTE_HUD_BASE)
	_btn_mexer.add_theme_font_size_override("font_size", 12)
	_btn_mexer.pressed.connect(_ao_mexer_pocao)
	vbox.add_child(_btn_mexer)


func _criar_botao_ingrediente(texto: String, icone_path: String, acao: Callable) -> Button:
	var btn := Button.new()
	btn.text = texto
	btn.icon = load(icone_path) as Texture2D
	btn.expand_icon = true
	btn.custom_minimum_size = Vector2(155, 44)
	btn.add_theme_font_override("font", FONTE_HUD_BASE)
	btn.add_theme_font_size_override("font_size", 10)
	btn.pressed.connect(acao)
	return btn


func _atualizar_ui_pocao(msg: String) -> void:
	if is_instance_valid(_label_status_pocao):
		_label_status_pocao.text = msg
	var qtd: int = int(_ing_flor) + int(_ing_mel) + int(_ing_agua)
	if is_instance_valid(_barra_preparo):
		_barra_preparo.value = float(qtd) * 20.0 + float(_mexidas) * 13.34
	if is_instance_valid(_liquido_cuia):
		if _mexidas >= 3:
			_liquido_cuia.color = Color(0.45, 1.0, 0.72, 1.0)
		elif qtd == 3:
			_liquido_cuia.color = Color(0.35, 0.88, 0.65, 0.95)
		elif qtd == 2:
			_liquido_cuia.color = Color(0.88, 0.75, 0.25, 0.9)
		elif qtd == 1:
			_liquido_cuia.color = Color(0.28, 0.72, 0.36, 0.85)
		else:
			_liquido_cuia.color = Color(0.16, 0.14, 0.16, 0.7)
	if is_instance_valid(_btn_mexer):
		_btn_mexer.disabled = (qtd < 3) or (_mexidas >= 3)
		_btn_mexer.text = "Mexer a Poção! (%d/3)" % _mexidas
		if qtd == 3 and _mexidas == 0 and is_instance_valid(_label_status_pocao):
			_label_status_pocao.text = "Todos os ingredientes estão na cuia! Agora clique em Mexer a Poção 3 vezes!"


func _ao_mexer_pocao() -> void:
	_mexidas += 1
	_tocar_sfx_pocao(1.0 + float(_mexidas) * 0.12)
	if _mexidas < 3:
		_atualizar_ui_pocao("Mexendo a Poção de Jurema... (%d/3)" % _mexidas)
	else:
		_atualizar_ui_pocao("★ Poção Sagrada da Jurema pronta! ★")
		_concluir_minigame_pocao()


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
