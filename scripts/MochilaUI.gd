extends CanvasLayer
## Interface da Mochila (Inventário) e Diário Mágico com navegação híbrida (Mouse + WASD/Setas + Enter).
## Abre e fecha com a tecla F durante a gameplay, pausando o movimento do jogador.

const TOTAL_SLOTS: int = 12
const COLUNAS_GRID: int = 4

const SOM_ABRIR: AudioStream = preload("res://audios/itens/diario_abrir.ogg")
const SOM_FECHAR: AudioStream = preload("res://audios/itens/diario_fechar.ogg")
const SOM_VIRAR_PAGINA: AudioStream = preload("res://audios/itens/virar_pagina.ogg")
const SOM_NAVEGAR: AudioStream = preload("res://audios/ui/menu_navegar.ogg")
const SOM_CONFIRMAR: AudioStream = preload("res://audios/ui/menu_confirmar.ogg")
const FONTE_PIXEL: FontFile = preload("res://assets/fonts/RevMiniPixel.ttf")

var _aberta: bool = false
var _aba_diario_ativa: bool = false
var _slot_selecionado: int = 0
var _botoes_slots: Array[Button] = []
var _player_bloqueado_por_mim: Node = null
var _sfx: AudioStreamPlayer
var _estilo_slot_normal: StyleBoxFlat
var _estilo_slot_foco: StyleBoxFlat
var _estilo_slot_diario: StyleBoxFlat
var _estilo_slot_vazio: StyleBoxFlat

@onready var botao_hud_mochila: Button = find_child("BotaoHUDMochila", true, false) as Button
@onready var painel_root: Control = find_child("PainelMochilaRoot", true, false) as Control
@onready var janela_pergaminho: Control = find_child("JanelaPergaminho", true, false) as Control

@onready var btn_aba_mochila: Button = find_child("BtnAbaMochila", true, false) as Button
@onready var btn_aba_diario: Button = find_child("BtnAbaDiario", true, false) as Button
@onready var btn_fechar: Button = find_child("BtnFecharMochila", true, false) as Button

@onready var conteudo_mochila: Control = find_child("ConteudoMochila", true, false) as Control
@onready var grid_slots: GridContainer = find_child("GridSlots", true, false) as GridContainer
@onready var icone_detalhe: TextureRect = find_child("IconeDetalhe", true, false) as TextureRect
@onready var lbl_nome_detalhe: Label = find_child("LabelNomeDetalhe", true, false) as Label
@onready var lbl_categoria_detalhe: Label = find_child("LabelCategoriaDetalhe", true, false) as Label
@onready var rich_desc_detalhe: RichTextLabel = find_child("RichDescDetalhe", true, false) as RichTextLabel
@onready var btn_acao_item: Button = find_child("BtnAcaoItem", true, false) as Button

@onready var conteudo_diario: Control = find_child("ConteudoDiario", true, false) as Control
@onready var lista_registros_historia: VBoxContainer = find_child("ListaRegistrosHistoria", true, false) as VBoxContainer
@onready var lista_anotacoes_pessoais: VBoxContainer = find_child("ListaAnotacoesPessoais", true, false) as VBoxContainer
@onready var btn_nova_anotacao: Button = find_child("BtnNovaAnotacao", true, false) as Button
@onready var painel_editor_nota: Control = find_child("PainelEditorNota", true, false) as Control
@onready var edit_titulo_nota: LineEdit = find_child("EditTituloNota", true, false) as LineEdit
@onready var edit_texto_nota: TextEdit = find_child("EditTextoNota", true, false) as TextEdit
@onready var btn_salvar_nota: Button = find_child("BtnSalvarNota", true, false) as Button
@onready var btn_cancelar_nota: Button = find_child("BtnCancelarNota", true, false) as Button
@onready var lbl_status_diario: Label = find_child("LabelStatusDiario", true, false) as Label


func _ready() -> void:
	layer = 20
	_sfx = AudioStreamPlayer.new()
	_sfx.bus = &"efeitos" if AudioServer.get_bus_index("efeitos") != -1 else &"Master"
	add_child(_sfx)

	_criar_estilos_slots()
	_construir_grade_slots()

	if is_instance_valid(painel_root):
		painel_root.visible = false
	if is_instance_valid(painel_editor_nota):
		painel_editor_nota.visible = false
	if is_instance_valid(lbl_status_diario):
		lbl_status_diario.visible = false

	if is_instance_valid(botao_hud_mochila):
		botao_hud_mochila.pressed.connect(func() -> void: alternar())
	if is_instance_valid(btn_aba_mochila):
		btn_aba_mochila.pressed.connect(func() -> void: _mostrar_aba(false))
	if is_instance_valid(btn_aba_diario):
		btn_aba_diario.pressed.connect(func() -> void: _mostrar_aba(true))
	if is_instance_valid(btn_fechar):
		btn_fechar.pressed.connect(fechar)
	if is_instance_valid(btn_acao_item):
		btn_acao_item.pressed.connect(_on_acao_item_pressed)
	if is_instance_valid(btn_nova_anotacao):
		btn_nova_anotacao.pressed.connect(_abrir_editor_nota)
	if is_instance_valid(btn_salvar_nota):
		btn_salvar_nota.pressed.connect(_on_salvar_nota_pressed)
	if is_instance_valid(btn_cancelar_nota):
		btn_cancelar_nota.pressed.connect(_fechar_editor_nota)

	var inv: Node = get_node_or_null("/root/InventoryManager")
	if is_instance_valid(inv):
		if inv.has_signal("inventario_atualizado"):
			inv.connect("inventario_atualizado", _atualizar_grade_e_detalhes)
		if inv.has_signal("diario_atualizado"):
			inv.connect("diario_atualizado", _atualizar_diario)


func _process(_delta: float) -> void:
	var pode_usar: bool = _cena_permite_mochila()
	if not pode_usar and _aberta:
		fechar(true)
	if is_instance_valid(botao_hud_mochila):
		botao_hud_mochila.visible = pode_usar and not _aberta and not _ha_menu_bloqueante_aberto()


func _input(event: InputEvent) -> void:
	if not _cena_permite_mochila():
		return

	var digitando_nota: bool = _esta_digitando_texto()

	# Tecla F abre/fecha a Mochila (respeitando digitação em LineEdit/TextEdit)
	if not digitando_nota and event is InputEventKey and event.is_pressed() and not event.is_echo():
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

	# ESC fecha o editor de nota ou a mochila sem abrir o menu de opções por trás
	if event.is_action_pressed("ui_cancel"):
		if is_instance_valid(painel_editor_nota) and painel_editor_nota.visible:
			_fechar_editor_nota()
		else:
			fechar()
		get_viewport().set_input_as_handled()
		return

	# Navegação WASD complementar às setas (ui_left/right/up/down) quando não estiver digitando texto
	if not digitando_nota and event is InputEventKey and event.is_pressed() and not event.is_echo():
		var key_ev: InputEventKey = event as InputEventKey
		if not _aba_diario_ativa:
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


func abrir(ir_para_diario: bool = false) -> void:
	if _aberta or not _cena_permite_mochila():
		return
	_aberta = true
	_bloquear_jogador(true)
	_atualizar_grade_e_detalhes()
	_atualizar_diario()
	_mostrar_aba(ir_para_diario, false)

	if is_instance_valid(painel_root):
		painel_root.visible = true
		painel_root.modulate.a = 0.0
		if is_instance_valid(janela_pergaminho):
			janela_pergaminho.scale = Vector2(0.94, 0.94)
			janela_pergaminho.pivot_offset = janela_pergaminho.size * 0.5
		var tw: Tween = create_tween().set_parallel(true)
		tw.tween_property(painel_root, "modulate:a", 1.0, 0.18).set_trans(Tween.TRANS_SINE)
		if is_instance_valid(janela_pergaminho):
			tw.tween_property(janela_pergaminho, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	_tocar_sfx(SOM_ABRIR)
	_notificar_manager(true)


func fechar(imediato: bool = false) -> void:
	if not _aberta:
		return
	_aberta = false
	_fechar_editor_nota()
	_bloquear_jogador(false)
	_notificar_manager(false)

	if not is_instance_valid(painel_root):
		return

	if imediato:
		painel_root.visible = false
		return

	_tocar_sfx(SOM_FECHAR)
	var tw: Tween = create_tween()
	tw.tween_property(painel_root, "modulate:a", 0.0, 0.15)
	tw.tween_callback(func() -> void: painel_root.visible = false)


func _mostrar_aba(diario: bool, tocar_som: bool = true) -> void:
	_aba_diario_ativa = diario
	if tocar_som:
		_tocar_sfx(SOM_VIRAR_PAGINA)

	if is_instance_valid(conteudo_mochila):
		conteudo_mochila.visible = not diario
	if is_instance_valid(conteudo_diario):
		conteudo_diario.visible = diario

	if is_instance_valid(btn_aba_mochila) and is_instance_valid(btn_aba_diario):
		btn_aba_mochila.modulate = Color(0.8, 0.78, 0.74, 1.0) if diario else Color(1.16, 1.1, 0.96, 1.0)
		btn_aba_diario.modulate = Color(1.16, 1.1, 0.96, 1.0) if diario else Color(0.8, 0.78, 0.74, 1.0)

	if diario:
		_atualizar_diario()
		if is_instance_valid(btn_nova_anotacao):
			btn_nova_anotacao.grab_focus()
	else:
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
			if _aberta and not _aba_diario_ativa:
				btn.grab_focus()
		)
		btn.pressed.connect(_on_slot_acionado.bind(idx))

		grid_slots.add_child(btn)
		_botoes_slots.append(btn)

	# Conecta vizinhos explícitos para navegação 100% fluida por setas/teclado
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
		elif is_instance_valid(btn_aba_mochila):
			b.focus_neighbor_top = b.get_path_to(btn_aba_mochila)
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
	if _aberta:
		_tocar_sfx(SOM_NAVEGAR)
	_exibir_detalhes_slot(idx)


func _on_slot_acionado(idx: int) -> void:
	_slot_selecionado = idx
	_exibir_detalhes_slot(idx)
	var itens: Array = _obter_lista_itens()
	if idx < itens.size() and itens[idx] is Dictionary:
		var item: Dictionary = itens[idx] as Dictionary
		if str(item.get("id", "")) == "diario_magico":
			_mostrar_aba(true)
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
			btn_acao_item.text = "ABRIR DIÁRIO [Enter]" if eh_diario else "EXAMINAR ITEM [Enter]"
	else:
		if is_instance_valid(icone_detalhe):
			icone_detalhe.texture = null
			icone_detalhe.visible = false
		if is_instance_valid(lbl_nome_detalhe):
			lbl_nome_detalhe.text = "Espaço Vazio"
		if is_instance_valid(lbl_categoria_detalhe):
			lbl_categoria_detalhe.text = "Mochila do Estudante"
		if is_instance_valid(rich_desc_detalhe):
			rich_desc_detalhe.text = "Explore os quadros do Museu e as fases históricas do Ceará para coletar artefatos, pistas e fragmentos para sua mochila."
		if is_instance_valid(btn_acao_item):
			btn_acao_item.visible = false


func _atualizar_diario() -> void:
	var inv: Node = get_node_or_null("/root/InventoryManager")
	if not is_instance_valid(inv):
		return

	# 1. Registros históricos (prólogo + fases concluídas + quadros examinados)
	if is_instance_valid(lista_registros_historia):
		for c: Node in lista_registros_historia.get_children():
			c.queue_free()
		var entradas: Array = inv.call("obter_entradas_diario") if inv.has_method("obter_entradas_diario") else []
		for e in entradas:
			if e is Dictionary:
				lista_registros_historia.add_child(_criar_card_diario(
					str((e as Dictionary).get("titulo", "Descoberta")),
					str((e as Dictionary).get("periodo", "Ceará")),
					str((e as Dictionary).get("texto", "")),
					Color(0.28, 0.19, 0.11, 0.85)
				))

	# 2. Anotações pessoais do personagem
	if is_instance_valid(lista_anotacoes_pessoais):
		for c: Node in lista_anotacoes_pessoais.get_children():
			c.queue_free()
		var notas: Array = inv.call("obter_anotacoes_pessoais") if inv.has_method("obter_anotacoes_pessoais") else []
		if notas.is_empty():
			var vazio: Label = Label.new()
			vazio.text = "Nenhuma anotação pessoal ainda.\nClique em '+ REGISTRAR ANOTAÇÃO' para escrever suas reflexões!"
			vazio.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			vazio.add_theme_font_override("font", FONTE_PIXEL)
			vazio.add_theme_font_size_override("font_size", 13)
			vazio.add_theme_color_override("font_color", Color(0.45, 0.32, 0.2, 0.85))
			lista_anotacoes_pessoais.add_child(vazio)
		else:
			for n in notas:
				if n is Dictionary:
					lista_anotacoes_pessoais.add_child(_criar_card_diario(
						str((n as Dictionary).get("titulo", "Minha Anotação")),
						"Anotado em %s" % str((n as Dictionary).get("data", "")),
						str((n as Dictionary).get("texto", "")),
						Color(0.22, 0.3, 0.18, 0.88)
					))


func _criar_card_diario(titulo: String, subtitulo: String, corpo: String, cor_fundo: Color) -> PanelContainer:
	var card: PanelContainer = PanelContainer.new()
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = cor_fundo
	sb.set_border_width_all(2)
	sb.border_color = Color(0.82, 0.68, 0.42, 0.85)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 12.0
	sb.content_margin_right = 12.0
	sb.content_margin_top = 8.0
	sb.content_margin_bottom = 8.0
	card.add_theme_stylebox_override("panel", sb)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 4)
	card.add_child(vbox)

	var l_tit: Label = Label.new()
	l_tit.text = titulo
	l_tit.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l_tit.add_theme_font_override("font", FONTE_PIXEL)
	l_tit.add_theme_font_size_override("font_size", 15)
	l_tit.add_theme_color_override("font_color", Color(1.0, 0.88, 0.52, 1.0))
	vbox.add_child(l_tit)

	var l_sub: Label = Label.new()
	l_sub.text = subtitulo
	l_sub.add_theme_font_override("font", FONTE_PIXEL)
	l_sub.add_theme_font_size_override("font_size", 11)
	l_sub.add_theme_color_override("font_color", Color(0.85, 0.78, 0.64, 0.9))
	vbox.add_child(l_sub)

	var l_txt: Label = Label.new()
	l_txt.text = corpo
	l_txt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l_txt.add_theme_font_override("font", FONTE_PIXEL)
	l_txt.add_theme_font_size_override("font_size", 13)
	l_txt.add_theme_color_override("font_color", Color(0.96, 0.93, 0.86, 1.0))
	vbox.add_child(l_txt)

	return card


func _abrir_editor_nota() -> void:
	_tocar_sfx(SOM_CONFIRMAR)
	if is_instance_valid(painel_editor_nota):
		painel_editor_nota.visible = true
	if is_instance_valid(edit_titulo_nota):
		edit_titulo_nota.text = ""
		edit_titulo_nota.grab_focus()
	if is_instance_valid(edit_texto_nota):
		edit_texto_nota.text = ""


func _fechar_editor_nota() -> void:
	if is_instance_valid(painel_editor_nota):
		painel_editor_nota.visible = false
	if _aberta and _aba_diario_ativa and is_instance_valid(btn_nova_anotacao):
		btn_nova_anotacao.grab_focus()


func _on_salvar_nota_pressed() -> void:
	var titulo: String = edit_titulo_nota.text if is_instance_valid(edit_titulo_nota) else ""
	var texto: String = edit_texto_nota.text if is_instance_valid(edit_texto_nota) else ""
	if texto.strip_edges() == "":
		_mostrar_status_diario("Escreva uma reflexão antes de salvar!", Color(1.0, 0.65, 0.5, 1.0))
		return

	var inv: Node = get_node_or_null("/root/InventoryManager")
	if is_instance_valid(inv) and inv.has_method("adicionar_anotacao_pessoal"):
		inv.call("adicionar_anotacao_pessoal", titulo, texto)

	_tocar_sfx(SOM_CONFIRMAR)
	_fechar_editor_nota()
	_atualizar_diario()
	_mostrar_status_diario("Anotação registrada no Diário Mágico!", Color(0.62, 0.98, 0.65, 1.0))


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
	if cena.name == "TelaInicial" or p.contains("title_screen") or p.contains("personagens") or p.contains("jogos_salvos"):
		return false
	return true


func _ha_menu_bloqueante_aberto() -> bool:
	var cena: Node = get_tree().current_scene
	if not is_instance_valid(cena):
		return false
	for nome_painel: String in ["options_menu", "ModalQuadroHistorico", "PainelDialogo", "PainelGuiaComoJogar", "PainelDialogoFase1"]:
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
