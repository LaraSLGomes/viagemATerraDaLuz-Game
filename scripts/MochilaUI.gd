extends CanvasLayer
## Interface da Mochila (Inventário) e Caderno/Diário Mágico estilo Minecraft Book & Quill.
## Abre/fecha com F durante a gameplay, suporta Mouse + WASD/Setas + Enter e pausa o jogador enquanto aberta.

const TOTAL_SLOTS: int = 12
const COLUNAS_GRID: int = 4

const SOM_ABRIR: AudioStream = preload("res://audios/itens/diario_abrir.ogg")
const SOM_FECHAR: AudioStream = preload("res://audios/itens/diario_fechar.ogg")
const SOM_VIRAR_PAGINA: AudioStream = preload("res://audios/itens/virar_pagina.ogg")
const SOM_NAVEGAR: AudioStream = preload("res://audios/ui/menu_navegar.ogg")
const SOM_CONFIRMAR: AudioStream = preload("res://audios/ui/menu_confirmar.ogg")
const FONTE_PIXEL: FontFile = preload("res://assets/fonts/RevMiniPixel.ttf")

var _aberta: bool = false
var _caderno_aberto: bool = false
var _escrevendo_nota: bool = false
var _slot_selecionado: int = 0
var _pagina_hist_idx: int = 0
var _pagina_nota_idx: int = 0
var _botoes_slots: Array[Button] = []
var _player_bloqueado_por_mim: Node = null
var _sfx: AudioStreamPlayer
var _estilo_slot_normal: StyleBoxFlat
var _estilo_slot_foco: StyleBoxFlat
var _estilo_slot_diario: StyleBoxFlat
var _estilo_slot_vazio: StyleBoxFlat

@onready var botao_hud_mochila: Button = find_child("BotaoHUDMochila", true, false) as Button
@onready var painel_root: Control = find_child("PainelMochilaRoot", true, false) as Control
@onready var center_mochila: Control = find_child("CenterMochila", true, false) as Control
@onready var janela_pergaminho: Control = find_child("JanelaPergaminho", true, false) as Control
@onready var btn_fechar: Button = find_child("BtnFecharMochila", true, false) as Button

@onready var grid_slots: GridContainer = find_child("GridSlots", true, false) as GridContainer
@onready var icone_detalhe: TextureRect = find_child("IconeDetalhe", true, false) as TextureRect
@onready var lbl_nome_detalhe: Label = find_child("LabelNomeDetalhe", true, false) as Label
@onready var lbl_categoria_detalhe: Label = find_child("LabelCategoriaDetalhe", true, false) as Label
@onready var rich_desc_detalhe: RichTextLabel = find_child("RichDescDetalhe", true, false) as RichTextLabel
@onready var btn_acao_item: Button = find_child("BtnAcaoItem", true, false) as Button

# Caderno aberto estilo Minecraft
@onready var painel_caderno: Control = find_child("PainelCadernoMinecraft", true, false) as Control
@onready var livro_aberto: Control = find_child("LivroAberto", true, false) as Control
@onready var lbl_num_pag_esq: Label = find_child("LabelNumPagEsq", true, false) as Label
@onready var lbl_titulo_pag_esq: Label = find_child("LabelTituloPagEsq", true, false) as Label
@onready var lbl_periodo_pag_esq: Label = find_child("LabelPeriodoPagEsq", true, false) as Label
@onready var rich_texto_pag_esq: RichTextLabel = find_child("RichTextoPagEsq", true, false) as RichTextLabel
@onready var btn_pag_hist_ant: Button = find_child("BtnPagHistAnt", true, false) as Button
@onready var btn_pag_hist_prox: Button = find_child("BtnPagHistProx", true, false) as Button

@onready var lbl_num_pag_dir: Label = find_child("LabelNumPagDir", true, false) as Label
@onready var modo_leitura_nota: Control = find_child("ModoLeituraNota", true, false) as Control
@onready var lbl_titulo_nota: Label = find_child("LabelTituloNotaAtual", true, false) as Label
@onready var lbl_data_nota: Label = find_child("LabelDataNotaAtual", true, false) as Label
@onready var rich_texto_nota: RichTextLabel = find_child("RichTextoNotaAtual", true, false) as RichTextLabel
@onready var btn_pag_nota_ant: Button = find_child("BtnPagNotaAnt", true, false) as Button
@onready var btn_pag_nota_prox: Button = find_child("BtnPagNotaProx", true, false) as Button
@onready var btn_nova_anotacao: Button = find_child("BtnNovaAnotacao", true, false) as Button

@onready var modo_escrita_nota: Control = find_child("ModoEscritaNota", true, false) as Control
@onready var edit_titulo_nota: LineEdit = find_child("EditTituloNota", true, false) as LineEdit
@onready var edit_texto_nota: TextEdit = find_child("EditTextoNota", true, false) as TextEdit
@onready var btn_salvar_nota: Button = find_child("BtnSalvarNota", true, false) as Button
@onready var btn_cancelar_nota: Button = find_child("BtnCancelarNota", true, false) as Button

@onready var lbl_status_diario: Label = find_child("LabelStatusDiario", true, false) as Label
@onready var btn_voltar_mochila: Button = find_child("BtnVoltarMochila", true, false) as Button
@onready var btn_fechar_caderno: Button = find_child("BtnFecharCaderno", true, false) as Button


func _ready() -> void:
	layer = 20
	_sfx = AudioStreamPlayer.new()
	_sfx.bus = &"efeitos" if AudioServer.get_bus_index("efeitos") != -1 else &"Master"
	add_child(_sfx)

	_criar_estilos_slots()
	_construir_grade_slots()

	if is_instance_valid(painel_root):
		painel_root.visible = false
	if is_instance_valid(painel_caderno):
		painel_caderno.visible = false
	if is_instance_valid(modo_escrita_nota):
		modo_escrita_nota.visible = false
	if is_instance_valid(lbl_status_diario):
		lbl_status_diario.visible = false

	if is_instance_valid(botao_hud_mochila):
		botao_hud_mochila.pressed.connect(func() -> void: alternar())
	if is_instance_valid(btn_fechar):
		btn_fechar.pressed.connect(fechar)
	if is_instance_valid(btn_acao_item):
		btn_acao_item.pressed.connect(_on_acao_item_pressed)

	if is_instance_valid(btn_pag_hist_ant):
		btn_pag_hist_ant.pressed.connect(func() -> void: _mudar_pagina_historia(-1))
	if is_instance_valid(btn_pag_hist_prox):
		btn_pag_hist_prox.pressed.connect(func() -> void: _mudar_pagina_historia(1))
	if is_instance_valid(btn_pag_nota_ant):
		btn_pag_nota_ant.pressed.connect(func() -> void: _mudar_pagina_nota(-1))
	if is_instance_valid(btn_pag_nota_prox):
		btn_pag_nota_prox.pressed.connect(func() -> void: _mudar_pagina_nota(1))

	if is_instance_valid(btn_nova_anotacao):
		btn_nova_anotacao.pressed.connect(_abrir_escrita_na_pagina)
	if is_instance_valid(btn_salvar_nota):
		btn_salvar_nota.pressed.connect(_on_salvar_nota_pressed)
	if is_instance_valid(btn_cancelar_nota):
		btn_cancelar_nota.pressed.connect(_fechar_escrita_na_pagina)

	if is_instance_valid(btn_voltar_mochila):
		btn_voltar_mochila.pressed.connect(_voltar_para_mochila)
	if is_instance_valid(btn_fechar_caderno):
		btn_fechar_caderno.pressed.connect(fechar)

	var inv: Node = get_node_or_null("/root/InventoryManager")
	if is_instance_valid(inv):
		if inv.has_signal("inventario_atualizado"):
			inv.connect("inventario_atualizado", _atualizar_grade_e_detalhes)
		if inv.has_signal("diario_atualizado"):
			inv.connect("diario_atualizado", _atualizar_paginas_caderno)


func _process(_delta: float) -> void:
	var pode_usar: bool = _cena_permite_mochila()
	if not pode_usar and _aberta:
		fechar(true)
	if is_instance_valid(botao_hud_mochila):
		botao_hud_mochila.visible = pode_usar and not _aberta and not _ha_menu_bloqueante_aberto()


func _input(event: InputEvent) -> void:
	if not _cena_permite_mochila():
		return

	var digitando: bool = _esta_digitando_texto()

	# Tecla F abre/fecha a mochila (sem interromper digitação nas páginas do caderno)
	if not digitando and event is InputEventKey and event.is_pressed() and not event.is_echo():
		var k: InputEventKey = event as InputEventKey
		var pressionou_f: bool = (k.keycode == KEY_F or k.physical_keycode == KEY_F) or (InputMap.has_action("abrir_mochila") and event.is_action_pressed("abrir_mochila"))
		if pressionou_f:
			if not _aberta and _ha_menu_bloqueante_aberto():
				return
			alternar()
			get_viewport().set_input_as_handled()
			return

	if not _aberta:
		return

	if event.is_action_pressed("ui_cancel"):
		if _escrevendo_nota:
			_fechar_escrita_na_pagina()
		elif _caderno_aberto:
			_voltar_para_mochila()
		else:
			fechar()
		get_viewport().set_input_as_handled()
		return

	if not digitando and event is InputEventKey and event.is_pressed() and not event.is_echo():
		var key_ev: InputEventKey = event as InputEventKey
		if _caderno_aberto:
			# No caderno aberto, A/← e D/→ viram as páginas do livro!
			if key_ev.keycode == KEY_A or key_ev.physical_keycode == KEY_A or key_ev.keycode == KEY_LEFT:
				_mudar_pagina_historia(-1)
				get_viewport().set_input_as_handled()
			elif key_ev.keycode == KEY_D or key_ev.physical_keycode == KEY_D or key_ev.keycode == KEY_RIGHT:
				_mudar_pagina_historia(1)
				get_viewport().set_input_as_handled()
		else:
			# Na mochila, WASD navega pela grade de slots
			if key_ev.keycode == KEY_D or key_ev.physical_keycode == KEY_D:
				_mover_foco_grid(1, 0)
				get_viewport().set_input_as_handled()
			elif key_ev.keycode == KEY_A or key_ev.physical_keycode == KEY_A:
				_mover_foco_grid(-1, 0)
				get_viewport().set_input_as_handled()
			elif key_ev.keycode == KEY_S or key_ev.physical_keycode == KEY_S:
				_mover_foco_grid(0, 1)
				get_viewport().set_input_as_handled()
			elif key_ev.keycode == KEY_W or key_ev.physical_keycode == KEY_W:
				_mover_foco_grid(0, -1)
				get_viewport().set_input_as_handled()


func esta_aberta() -> bool:
	return _aberta


func alternar() -> void:
	if _aberta:
		fechar()
	else:
		abrir(false)


func abrir(ir_direto_caderno: bool = false) -> void:
	if _aberta or not _cena_permite_mochila():
		return
	_aberta = true
	_bloquear_jogador(true)
	_atualizar_grade_e_detalhes()
	_atualizar_paginas_caderno()

	if is_instance_valid(painel_root):
		painel_root.visible = true
		painel_root.modulate.a = 0.0
		var tw: Tween = create_tween()
		tw.tween_property(painel_root, "modulate:a", 1.0, 0.16)

	if ir_direto_caderno:
		_abrir_caderno_minecraft(false)
	else:
		_caderno_aberto = false
		_escrevendo_nota = false
		if is_instance_valid(center_mochila):
			center_mochila.visible = true
		if is_instance_valid(painel_caderno):
			painel_caderno.visible = false
		if is_instance_valid(janela_pergaminho):
			janela_pergaminho.scale = Vector2(0.94, 0.94)
			janela_pergaminho.pivot_offset = janela_pergaminho.size * 0.5
			var tw_j: Tween = create_tween()
			tw_j.tween_property(janela_pergaminho, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_focar_slot(_slot_selecionado)

	_tocar_sfx(SOM_ABRIR)
	_notificar_manager(true)


func fechar(imediato: bool = false) -> void:
	if not _aberta:
		return
	_aberta = false
	_caderno_aberto = false
	_escrevendo_nota = false
	_fechar_escrita_na_pagina(false)
	_bloquear_jogador(false)
	_notificar_manager(false)

	if not is_instance_valid(painel_root):
		return
	if imediato:
		painel_root.visible = false
		return

	_tocar_sfx(SOM_FECHAR)
	var tw: Tween = create_tween()
	tw.tween_property(painel_root, "modulate:a", 0.0, 0.14)
	tw.tween_callback(func() -> void:
		painel_root.visible = false
		if is_instance_valid(painel_caderno):
			painel_caderno.visible = false
		if is_instance_valid(center_mochila):
			center_mochila.visible = true
	)


func _abrir_caderno_minecraft(tocar_som: bool = true) -> void:
	_caderno_aberto = true
	_escrevendo_nota = false
	if tocar_som:
		_tocar_sfx(SOM_ABRIR)
	if is_instance_valid(center_mochila):
		center_mochila.visible = false
	if is_instance_valid(painel_caderno):
		painel_caderno.visible = true
	if is_instance_valid(modo_leitura_nota):
		modo_leitura_nota.visible = true
	if is_instance_valid(modo_escrita_nota):
		modo_escrita_nota.visible = false

	_atualizar_paginas_caderno()

	if is_instance_valid(livro_aberto):
		livro_aberto.scale = Vector2(0.88, 0.88)
		livro_aberto.pivot_offset = livro_aberto.size * 0.5
		var tw: Tween = create_tween()
		tw.tween_property(livro_aberto, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	if is_instance_valid(btn_nova_anotacao):
		btn_nova_anotacao.grab_focus()


func _voltar_para_mochila() -> void:
	_tocar_sfx(SOM_FECHAR)
	_caderno_aberto = false
	_escrevendo_nota = false
	if is_instance_valid(painel_caderno):
		painel_caderno.visible = false
	if is_instance_valid(center_mochila):
		center_mochila.visible = true
	_atualizar_grade_e_detalhes()
	_focar_slot(_slot_selecionado)


func _criar_estilos_slots() -> void:
	_estilo_slot_normal = StyleBoxFlat.new()
	_estilo_slot_normal.bg_color = Color(0.28, 0.18, 0.11, 0.86)
	_estilo_slot_normal.set_border_width_all(2)
	_estilo_slot_normal.border_color = Color(0.76, 0.6, 0.36, 0.9)
	_estilo_slot_normal.set_corner_radius_all(6)

	_estilo_slot_diario = StyleBoxFlat.new()
	_estilo_slot_diario.bg_color = Color(0.36, 0.23, 0.11, 0.95)
	_estilo_slot_diario.set_border_width_all(3)
	_estilo_slot_diario.border_color = Color(0.98, 0.82, 0.38, 1.0)
	_estilo_slot_diario.set_corner_radius_all(6)

	_estilo_slot_foco = StyleBoxFlat.new()
	_estilo_slot_foco.bg_color = Color(0.48, 0.32, 0.16, 1.0)
	_estilo_slot_foco.set_border_width_all(3)
	_estilo_slot_foco.border_color = Color(1.0, 0.94, 0.56, 1.0)
	_estilo_slot_foco.set_corner_radius_all(6)

	_estilo_slot_vazio = StyleBoxFlat.new()
	_estilo_slot_vazio.bg_color = Color(0.2, 0.14, 0.09, 0.52)
	_estilo_slot_vazio.set_border_width_all(1)
	_estilo_slot_vazio.border_color = Color(0.54, 0.42, 0.28, 0.45)
	_estilo_slot_vazio.set_corner_radius_all(6)


func _construir_grade_slots() -> void:
	if not is_instance_valid(grid_slots):
		return
	for filho: Node in grid_slots.get_children():
		filho.queue_free()
	_botoes_slots.clear()

	grid_slots.columns = COLUNAS_GRID
	for idx: int in range(TOTAL_SLOTS):
		var btn: Button = Button.new()
		btn.name = "SlotMochila_%d" % idx
		btn.custom_minimum_size = Vector2(92, 92)
		btn.focus_mode = Control.FOCUS_ALL
		btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		btn.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		btn.expand_icon = false
		btn.add_theme_font_override("font", FONTE_PIXEL)
		btn.add_theme_font_size_override("font_size", 11)
		btn.add_theme_color_override("font_color", Color(1.0, 0.94, 0.78, 1.0))
		btn.add_theme_stylebox_override("focus", _estilo_slot_foco)
		btn.add_theme_stylebox_override("hover", _estilo_slot_foco)
		btn.add_theme_stylebox_override("pressed", _estilo_slot_normal)

		btn.focus_entered.connect(_on_slot_focado.bind(idx))
		btn.mouse_entered.connect(func() -> void:
			if _aberta and not _caderno_aberto:
				btn.grab_focus()
		)
		btn.pressed.connect(_on_slot_acionado.bind(idx))

		grid_slots.add_child(btn)
		_botoes_slots.append(btn)

	for i: int in range(TOTAL_SLOTS):
		var b: Button = _botoes_slots[i]
		var col: int = i % COLUNAS_GRID
		var lin: int = i / COLUNAS_GRID
		if col > 0:
			b.focus_neighbor_left = b.get_path_to(_botoes_slots[i - 1])
		if col < COLUNAS_GRID - 1 and i + 1 < TOTAL_SLOTS:
			b.focus_neighbor_right = b.get_path_to(_botoes_slots[i + 1])
		elif is_instance_valid(btn_acao_item):
			b.focus_neighbor_right = b.get_path_to(btn_acao_item)
		if lin > 0:
			b.focus_neighbor_top = b.get_path_to(_botoes_slots[i - COLUNAS_GRID])
		elif is_instance_valid(btn_fechar):
			b.focus_neighbor_top = b.get_path_to(btn_fechar)
		if i + COLUNAS_GRID < TOTAL_SLOTS:
			b.focus_neighbor_bottom = b.get_path_to(_botoes_slots[i + COLUNAS_GRID])


func _mover_foco_grid(dx: int, dy: int) -> void:
	if _botoes_slots.is_empty():
		return
	var col: int = _slot_selecionado % COLUNAS_GRID
	var lin: int = _slot_selecionado / COLUNAS_GRID
	var total_linhas: int = int(ceil(float(TOTAL_SLOTS) / float(COLUNAS_GRID)))
	var nova_col: int = clampi(col + dx, 0, COLUNAS_GRID - 1)
	var nova_lin: int = clampi(lin + dy, 0, total_linhas - 1)
	var novo_idx: int = clampi(nova_lin * COLUNAS_GRID + nova_col, 0, TOTAL_SLOTS - 1)
	_focar_slot(novo_idx)


func _focar_slot(idx: int) -> void:
	var valido: int = clampi(idx, 0, _botoes_slots.size() - 1)
	if valido >= 0 and valido < _botoes_slots.size() and is_instance_valid(_botoes_slots[valido]):
		_slot_selecionado = valido
		_botoes_slots[valido].grab_focus()
		_exibir_detalhes_slot(valido)


func _atualizar_grade_e_detalhes() -> void:
	var itens: Array = _obter_lista_itens()
	for idx: int in range(_botoes_slots.size()):
		var btn: Button = _botoes_slots[idx]
		if not is_instance_valid(btn):
			continue
		if idx < itens.size() and itens[idx] is Dictionary:
			var item: Dictionary = itens[idx] as Dictionary
			var icone_path: String = str(item.get("icone", ""))
			btn.icon = load(icone_path) as Texture2D if (icone_path != "" and ResourceLoader.exists(icone_path)) else null
			var qtd: int = int(item.get("quantidade", 1))
			var eh_diario: bool = str(item.get("id", "")) == "diario_magico"
			btn.text = "DIÁRIO" if eh_diario else ("x%d" % qtd if qtd > 1 else _abreviar(str(item.get("nome", "Item")), 10))
			btn.add_theme_stylebox_override("normal", _estilo_slot_diario if eh_diario else _estilo_slot_normal)
		else:
			btn.icon = null
			btn.text = ""
			btn.add_theme_stylebox_override("normal", _estilo_slot_vazio)

	_exibir_detalhes_slot(_slot_selecionado)


func _on_slot_focado(idx: int) -> void:
	_slot_selecionado = idx
	if _aberta and not _caderno_aberto:
		_tocar_sfx(SOM_NAVEGAR)
	_exibir_detalhes_slot(idx)


func _on_slot_acionado(idx: int) -> void:
	_slot_selecionado = idx
	_exibir_detalhes_slot(idx)
	var itens: Array = _obter_lista_itens()
	if idx < itens.size() and itens[idx] is Dictionary:
		var item: Dictionary = itens[idx] as Dictionary
		if str(item.get("id", "")) == "diario_magico":
			_abrir_caderno_minecraft(true)
			return
		_tocar_sfx(SOM_CONFIRMAR)
		if is_instance_valid(rich_desc_detalhe):
			var tw: Tween = create_tween()
			tw.tween_property(rich_desc_detalhe, "modulate", Color(1.25, 1.18, 0.9, 1.0), 0.12)
			tw.tween_property(rich_desc_detalhe, "modulate", Color.WHITE, 0.2)


func _on_acao_item_pressed() -> void:
	_on_slot_acionado(_slot_selecionado)


func _exibir_detalhes_slot(idx: int) -> void:
	var itens: Array = _obter_lista_itens()
	if idx < itens.size() and itens[idx] is Dictionary:
		var item: Dictionary = itens[idx] as Dictionary
		var icone_path: String = str(item.get("icone", ""))
		if is_instance_valid(icone_detalhe):
			icone_detalhe.texture = load(icone_path) as Texture2D if (icone_path != "" and ResourceLoader.exists(icone_path)) else null
			icone_detalhe.visible = icone_detalhe.texture != null
		if is_instance_valid(lbl_nome_detalhe):
			lbl_nome_detalhe.text = str(item.get("nome", "Artefato"))
		if is_instance_valid(lbl_categoria_detalhe):
			var qtd: int = int(item.get("quantidade", 1))
			lbl_categoria_detalhe.text = "%s  •  Qtd: %d" % [str(item.get("categoria", "Item")), qtd]
		if is_instance_valid(rich_desc_detalhe):
			rich_desc_detalhe.text = str(item.get("descricao", ""))
		if is_instance_valid(btn_acao_item):
			var eh_diario: bool = str(item.get("id", "")) == "diario_magico"
			btn_acao_item.visible = true
			btn_acao_item.text = "ABRIR CADERNO [Enter]" if eh_diario else "EXAMINAR ITEM [Enter]"
	else:
		if is_instance_valid(icone_detalhe):
			icone_detalhe.texture = null
			icone_detalhe.visible = false
		if is_instance_valid(lbl_nome_detalhe):
			lbl_nome_detalhe.text = "Espaço Vazio"
		if is_instance_valid(lbl_categoria_detalhe):
			lbl_categoria_detalhe.text = "Mochila do Viajante"
		if is_instance_valid(rich_desc_detalhe):
			rich_desc_detalhe.text = "Explore os quadros do Museu e as fases históricas do Ceará para guardar artefatos, pistas e fragmentos nesta mochila."
		if is_instance_valid(btn_acao_item):
			btn_acao_item.visible = false


# ============================================================================
# LÓGICA DO CADERNO ABERTO ESTILO MINECRAFT (BOOK & QUILL)
# ============================================================================
func _atualizar_paginas_caderno() -> void:
	var inv: Node = get_node_or_null("/root/InventoryManager")
	if not is_instance_valid(inv):
		return

	# Página esquerda: Registros Históricos paginados
	var entradas: Array = inv.call("obter_entradas_diario") if inv.has_method("obter_entradas_diario") else []
	var total_hist: int = maxi(1, entradas.size())
	_pagina_hist_idx = clampi(_pagina_hist_idx, 0, total_hist - 1)

	if is_instance_valid(lbl_num_pag_esq):
		lbl_num_pag_esq.text = "Pág. %d de %d" % [_pagina_hist_idx + 1, total_hist]

	if _pagina_hist_idx < entradas.size() and entradas[_pagina_hist_idx] is Dictionary:
		var e: Dictionary = entradas[_pagina_hist_idx] as Dictionary
		if is_instance_valid(lbl_titulo_pag_esq):
			lbl_titulo_pag_esq.text = str(e.get("titulo", "Descoberta"))
		if is_instance_valid(lbl_periodo_pag_esq):
			lbl_periodo_pag_esq.text = str(e.get("periodo", "Ceará"))
		if is_instance_valid(rich_texto_pag_esq):
			rich_texto_pag_esq.text = str(e.get("texto", ""))

	if is_instance_valid(btn_pag_hist_ant):
		btn_pag_hist_ant.disabled = _pagina_hist_idx <= 0
	if is_instance_valid(btn_pag_hist_prox):
		btn_pag_hist_prox.disabled = _pagina_hist_idx >= entradas.size() - 1

	# Página direita: Anotações Pessoais paginadas
	var notas: Array = inv.call("obter_anotacoes_pessoais") if inv.has_method("obter_anotacoes_pessoais") else []
	if notas.is_empty():
		_pagina_nota_idx = 0
		if is_instance_valid(lbl_num_pag_dir):
			lbl_num_pag_dir.text = "Nova Página" if _escrevendo_nota else "0 notas"
		if is_instance_valid(lbl_titulo_nota):
			lbl_titulo_nota.text = "Página em Branco"
		if is_instance_valid(lbl_data_nota):
			lbl_data_nota.text = ""
		if is_instance_valid(rich_texto_nota):
			rich_texto_nota.text = "Esta página do seu caderno ainda está em branco.\n\nClique em 'Escrever Página' abaixo para anotar suas descobertas e reflexões sobre o Ceará!"
		if is_instance_valid(btn_pag_nota_ant):
			btn_pag_nota_ant.disabled = true
		if is_instance_valid(btn_pag_nota_prox):
			btn_pag_nota_prox.disabled = true
	else:
		_pagina_nota_idx = clampi(_pagina_nota_idx, 0, notas.size() - 1)
		var nota: Dictionary = notas[_pagina_nota_idx] as Dictionary
		if is_instance_valid(lbl_num_pag_dir):
			lbl_num_pag_dir.text = "Nova Página" if _escrevendo_nota else ("Nota %d de %d" % [_pagina_nota_idx + 1, notas.size()])
		if is_instance_valid(lbl_titulo_nota):
			lbl_titulo_nota.text = str(nota.get("titulo", "Minha Anotação"))
		if is_instance_valid(lbl_data_nota):
			lbl_data_nota.text = "Registrado em %s" % str(nota.get("data", ""))
		if is_instance_valid(rich_texto_nota):
			rich_texto_nota.text = str(nota.get("texto", ""))
		if is_instance_valid(btn_pag_nota_ant):
			btn_pag_nota_ant.disabled = _pagina_nota_idx <= 0
		if is_instance_valid(btn_pag_nota_prox):
			btn_pag_nota_prox.disabled = _pagina_nota_idx >= notas.size() - 1


func _mudar_pagina_historia(delta_pag: int) -> void:
	var inv: Node = get_node_or_null("/root/InventoryManager")
	var entradas: Array = inv.call("obter_entradas_diario") if is_instance_valid(inv) and inv.has_method("obter_entradas_diario") else []
	var novo: int = clampi(_pagina_hist_idx + delta_pag, 0, maxi(0, entradas.size() - 1))
	if novo != _pagina_hist_idx:
		_pagina_hist_idx = novo
		_tocar_sfx(SOM_VIRAR_PAGINA)
		_atualizar_paginas_caderno()


func _mudar_pagina_nota(delta_pag: int) -> void:
	var inv: Node = get_node_or_null("/root/InventoryManager")
	var notas: Array = inv.call("obter_anotacoes_pessoais") if is_instance_valid(inv) and inv.has_method("obter_anotacoes_pessoais") else []
	var novo: int = clampi(_pagina_nota_idx + delta_pag, 0, maxi(0, notas.size() - 1))
	if novo != _pagina_nota_idx:
		_pagina_nota_idx = novo
		_tocar_sfx(SOM_VIRAR_PAGINA)
		_atualizar_paginas_caderno()


func _abrir_escrita_na_pagina() -> void:
	_escrevendo_nota = true
	_tocar_sfx(SOM_VIRAR_PAGINA)
	if is_instance_valid(modo_leitura_nota):
		modo_leitura_nota.visible = false
	if is_instance_valid(modo_escrita_nota):
		modo_escrita_nota.visible = true
	if is_instance_valid(lbl_num_pag_dir):
		lbl_num_pag_dir.text = "Escrevendo..."
	if is_instance_valid(edit_titulo_nota):
		edit_titulo_nota.text = ""
		edit_titulo_nota.grab_focus()
	if is_instance_valid(edit_texto_nota):
		edit_texto_nota.text = ""


func _fechar_escrita_na_pagina(devolver_foco: bool = true) -> void:
	_escrevendo_nota = false
	if is_instance_valid(modo_escrita_nota):
		modo_escrita_nota.visible = false
	if is_instance_valid(modo_leitura_nota):
		modo_leitura_nota.visible = true
	_atualizar_paginas_caderno()
	if devolver_foco and _aberta and _caderno_aberto and is_instance_valid(btn_nova_anotacao):
		btn_nova_anotacao.grab_focus()


func _on_salvar_nota_pressed() -> void:
	var titulo: String = edit_titulo_nota.text if is_instance_valid(edit_titulo_nota) else ""
	var texto: String = edit_texto_nota.text if is_instance_valid(edit_texto_nota) else ""
	if texto.strip_edges() == "":
		_mostrar_status_diario("Escreva algo na página antes de assinar!", Color(1.0, 0.72, 0.52, 1.0))
		return

	var inv: Node = get_node_or_null("/root/InventoryManager")
	if is_instance_valid(inv) and inv.has_method("adicionar_anotacao_pessoal"):
		inv.call("adicionar_anotacao_pessoal", titulo, texto)
		var notas: Array = inv.call("obter_anotacoes_pessoais") if inv.has_method("obter_anotacoes_pessoais") else []
		_pagina_nota_idx = maxi(0, notas.size() - 1)

	_tocar_sfx(SOM_CONFIRMAR)
	_fechar_escrita_na_pagina(true)
	_mostrar_status_diario("Página assinada e guardada no Diário Mágico!", Color(0.68, 1.0, 0.7, 1.0))


func _mostrar_status_diario(msg: String, cor: Color) -> void:
	if not is_instance_valid(lbl_status_diario):
		return
	lbl_status_diario.text = msg
	lbl_status_diario.add_theme_color_override("font_color", cor)
	lbl_status_diario.visible = true
	lbl_status_diario.modulate.a = 1.0
	var tw: Tween = create_tween()
	tw.tween_interval(2.4)
	tw.tween_property(lbl_status_diario, "modulate:a", 0.0, 0.35)
	tw.tween_callback(func() -> void: lbl_status_diario.visible = false)


func _obter_lista_itens() -> Array:
	var inv: Node = get_node_or_null("/root/InventoryManager")
	if is_instance_valid(inv) and inv.has_method("obter_itens"):
		return inv.call("obter_itens")
	return []


func _cena_permite_mochila() -> bool:
	var cena: Node = get_tree().current_scene
	if not is_instance_valid(cena):
		return false
	var p: String = cena.scene_file_path.to_lower()
	if cena.name == "TelaInicial" or p.contains("title_screen") or p.contains("personagens") or p.contains("jogos_salvos") or p.contains("tela_encerramento"):
		return false
	return true


func _ha_menu_bloqueante_aberto() -> bool:
	var cena: Node = get_tree().current_scene
	if not is_instance_valid(cena):
		return false
	for nome_painel: String in ["options_menu", "ModalQuadroHistorico", "PainelDialogo", "PainelGuiaComoJogar", "PainelDialogoFase1", "PainelDiscursoFinal"]:
		var n: Node = cena.find_child(nome_painel, true, false)
		if n is CanvasItem and (n as CanvasItem).visible:
			return true
	return false


func _esta_digitando_texto() -> bool:
	var foco: Control = get_viewport().gui_get_focus_owner()
	return foco is LineEdit or foco is TextEdit


func _bloquear_jogador(bloquear: bool) -> void:
	if bloquear:
		var p: Node = get_tree().get_first_node_in_group("player")
		if not is_instance_valid(p):
			var cena: Node = get_tree().current_scene
			if is_instance_valid(cena):
				p = cena.find_child("CharacterBody2D", true, false)
		if is_instance_valid(p):
			_player_bloqueado_por_mim = p
			p.set("bloqueado", true)
	else:
		if is_instance_valid(_player_bloqueado_por_mim):
			_player_bloqueado_por_mim.set("bloqueado", false)
			_player_bloqueado_por_mim = null


func _notificar_manager(aberta: bool) -> void:
	var inv: Node = get_node_or_null("/root/InventoryManager")
	if is_instance_valid(inv) and inv.has_signal("mochila_alternada"):
		inv.emit_signal("mochila_alternada", aberta)


func _abreviar(txt: String, max_len: int) -> String:
	return txt if txt.length() <= max_len else txt.substr(0, max_len - 1) + "…"


func _tocar_sfx(stream: AudioStream) -> void:
	if is_instance_valid(_sfx) and stream != null:
		_sfx.stream = stream
		_sfx.pitch_scale = randf_range(0.96, 1.04)
		_sfx.play()
