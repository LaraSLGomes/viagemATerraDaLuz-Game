extends Control
## Controlador do painel de Jogos Salvos (Save / Load Game) integrado ao Autoload SaveManager (JSON real).

signal fechar_jogos_salvos

const SOM_NAVEGAR: AudioStream = preload("res://audios/ui/menu_navegar.ogg")
const SOM_CONFIRMAR: AudioStream = preload("res://audios/ui/menu_confirmar.ogg")
const SOM_VOLTAR: AudioStream = preload("res://audios/ui/menu_voltar.ogg")
const CENA_MUSEU_FALLBACK: String = "res://cenas/museu_fase.tscn"

const ESCALA_NORMAL: Vector2 = Vector2.ONE
const ESCALA_HOVER: Vector2 = Vector2(1.04, 1.04)
const ESCALA_PRESSIONADO: Vector2 = Vector2(0.96, 0.96)

const COR_TITULO_OCUPADO: Color = Color(1.0, 0.88, 0.55, 1.0)
const COR_DETALHE_OCUPADO: Color = Color(0.94, 0.89, 0.78, 0.95)
const COR_TITULO_VAZIO: Color = Color(0.7, 0.65, 0.6, 1.0)
const COR_DETALHE_VAZIO: Color = Color(0.65, 0.6, 0.55, 0.8)

var _player_sfx: AudioStreamPlayer
var _tweens_botoes: Dictionary[Button, Tween] = {}
var _carregando: bool = false

@onready var btn_voltar: Button = find_child("BotaoVoltar", true, false) as Button
@onready var container_slots: VBoxContainer = find_child("SlotsContainer", true, false) as VBoxContainer


func _ready() -> void:
	_configurar_audio()
	_conectar_botoes_slots()
	atualizar_slots()
	_configurar_efeitos_botoes()
	visibility_changed.connect(_on_visibility_changed)
	if is_instance_valid(btn_voltar):
		btn_voltar.grab_focus()


func _on_visibility_changed() -> void:
	if visible:
		_carregando = false
		atualizar_slots()
		if is_instance_valid(btn_voltar):
			btn_voltar.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if not visible or _carregando:
		return
	if event.is_action_pressed("ui_cancel"):
		_on_botao_voltar_pressed()
		get_viewport().set_input_as_handled()


func _configurar_audio() -> void:
	_player_sfx = AudioStreamPlayer.new()
	_player_sfx.bus = &"efeitos" if AudioServer.get_bus_index("efeitos") != -1 else &"Master"
	add_child(_player_sfx)


func _tocar_sfx(stream: AudioStream) -> void:
	if is_instance_valid(_player_sfx) and stream != null:
		_player_sfx.stream = stream
		_player_sfx.pitch_scale = randf_range(0.96, 1.04)
		_player_sfx.play()


func _configurar_efeitos_botoes() -> void:
	for node: Node in find_children("*", "Button", true, false):
		var btn: Button = node as Button
		if not is_instance_valid(btn):
			continue
		btn.resized.connect(func() -> void: btn.pivot_offset = btn.size * 0.5)
		btn.pivot_offset = btn.size * 0.5
		btn.mouse_entered.connect(_ao_mouse_entrar_botao.bind(btn))
		btn.mouse_exited.connect(_ao_mouse_sair_botao.bind(btn))
		btn.button_down.connect(_ao_pressionar_botao.bind(btn))
		btn.button_up.connect(_ao_soltar_botao.bind(btn))


func _ao_mouse_entrar_botao(btn: Button) -> void:
	if btn.disabled:
		return
	_tocar_sfx(SOM_NAVEGAR)
	_animar_escala_botao(btn, ESCALA_HOVER, 0.12)


func _ao_mouse_sair_botao(btn: Button) -> void:
	_animar_escala_botao(btn, ESCALA_NORMAL, 0.14)


func _ao_pressionar_botao(btn: Button) -> void:
	if btn.disabled:
		return
	_animar_escala_botao(btn, ESCALA_PRESSIONADO, 0.08)


func _ao_soltar_botao(btn: Button) -> void:
	_animar_escala_botao(btn, ESCALA_HOVER if (btn.is_hovered() and not btn.disabled) else ESCALA_NORMAL, 0.1)


func _animar_escala_botao(btn: Button, target_scale: Vector2, duration: float) -> void:
	if _tweens_botoes.has(btn) and is_instance_valid(_tweens_botoes[btn]):
		_tweens_botoes[btn].kill()
	var tween: Tween = create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tween.tween_property(btn, "scale", target_scale, duration)
	_tweens_botoes[btn] = tween


func _conectar_botoes_slots() -> void:
	for slot_idx: int in range(1, 4):
		var slot_panel: PanelContainer = find_child("Slot_%d" % slot_idx, true, false) as PanelContainer
		if not is_instance_valid(slot_panel):
			continue
		var btn_carregar: Button = slot_panel.find_child("BotaoCarregar", true, false) as Button
		var btn_excluir: Button = slot_panel.find_child("BotaoExcluir", true, false) as Button
		if is_instance_valid(btn_carregar) and not btn_carregar.pressed.is_connected(_on_carregar_slot_pressed):
			btn_carregar.pressed.connect(_on_carregar_slot_pressed.bind(slot_idx))
		if is_instance_valid(btn_excluir) and not btn_excluir.pressed.is_connected(_on_excluir_slot_pressed):
			btn_excluir.pressed.connect(_on_excluir_slot_pressed.bind(slot_idx))


func _obter_save_manager() -> Node:
	var sm: Node = get_node_or_null("/root/SaveManager")
	if is_instance_valid(sm):
		return sm
	var script_sm: Script = load("res://scripts/SaveManager.gd") as Script
	if script_sm != null:
		var novo_sm: Node = script_sm.new()
		novo_sm.name = "SaveManager"
		get_tree().root.add_child(novo_sm)
		return novo_sm
	return null


## Lê os arquivos reais user://save_slot_1..3.json via SaveManager e atualiza os 3 slots.
func atualizar_slots() -> void:
	var sm: Node = _obter_save_manager()
	var slots_info: Array = sm.call("listar_slots") if is_instance_valid(sm) and sm.has_method("listar_slots") else []

	for slot_idx: int in range(1, 4):
		var slot_panel: PanelContainer = find_child("Slot_%d" % slot_idx, true, false) as PanelContainer
		if not is_instance_valid(slot_panel):
			continue

		var slot_data: Dictionary = slots_info[slot_idx - 1] if slot_idx - 1 < slots_info.size() else {"id": slot_idx, "ocupado": false}
		var ocupado: bool = bool(slot_data.get("ocupado", false))

		var lbl_nome: Label = slot_panel.find_child("LabelNomeSlot", true, false) as Label
		var lbl_detalhes: Label = slot_panel.find_child("LabelDetalhesSlot", true, false) as Label
		var btn_carregar: Button = slot_panel.find_child("BotaoCarregar", true, false) as Button
		var btn_excluir: Button = slot_panel.find_child("BotaoExcluir", true, false) as Button

		if is_instance_valid(lbl_nome):
			if ocupado:
				lbl_nome.text = "SLOT %d: %s" % [slot_idx, str(slot_data.get("nome", "Viajante"))]
				lbl_nome.add_theme_color_override("font_color", COR_TITULO_OCUPADO)
			else:
				lbl_nome.text = "SLOT %d: [ VAZIO ]" % slot_idx
				lbl_nome.add_theme_color_override("font_color", COR_TITULO_VAZIO)

		if is_instance_valid(lbl_detalhes):
			if ocupado:
				var qtd_fases: int = int(slot_data.get("fases_concluidas_qtd", 0))
				var qtd_itens: int = int(slot_data.get("itens_mochila_qtd", 0))
				lbl_detalhes.text = "%s  •  Quadros: %d  •  Mochila: %d\nSalvo em: %s  |  Tempo: %s" % [
					str(slot_data.get("fase", "Museu da UNIFOR • Hub")),
					qtd_fases,
					qtd_itens,
					str(slot_data.get("data", "--/--/---- --:--")),
					str(slot_data.get("tempo", "00h 00m"))
				]
				lbl_detalhes.add_theme_color_override("font_color", COR_DETALHE_OCUPADO)
			else:
				lbl_detalhes.text = "Nenhum progresso gravado neste pergaminho.\nInicie um Novo Jogo e salve pelo menu de pausa."
				lbl_detalhes.add_theme_color_override("font_color", COR_DETALHE_VAZIO)

		if is_instance_valid(btn_carregar):
			btn_carregar.disabled = not ocupado
		if is_instance_valid(btn_excluir):
			btn_excluir.disabled = not ocupado


func _on_carregar_slot_pressed(slot_idx: int) -> void:
	if _carregando:
		return
	var sm: Node = _obter_save_manager()
	if not is_instance_valid(sm) or not sm.has_method("carregar_jogo"):
		return

	var resultado: Dictionary = sm.call("carregar_jogo", slot_idx)
	if not bool(resultado.get("sucesso", false)):
		_tocar_sfx(SOM_VOLTAR)
		atualizar_slots()
		return

	_carregando = true
	_tocar_sfx(SOM_CONFIRMAR)
	var cena_destino: String = str(resultado.get("cena_path", CENA_MUSEU_FALLBACK))
	if cena_destino == "" or not ResourceLoader.exists(cena_destino):
		cena_destino = CENA_MUSEU_FALLBACK

	var tween: Tween = create_tween().set_parallel(true)
	tween.tween_property(self, "modulate:a", 0.0, 0.3)
	tween.chain().tween_callback(func() -> void:
		get_tree().change_scene_to_file(cena_destino)
	)


func _on_excluir_slot_pressed(slot_idx: int) -> void:
	_tocar_sfx(SOM_VOLTAR)
	var sm: Node = _obter_save_manager()
	if is_instance_valid(sm) and sm.has_method("excluir_save"):
		sm.call("excluir_save", slot_idx)
	atualizar_slots()


func _on_botao_voltar_pressed() -> void:
	_tocar_sfx(SOM_VOLTAR)
	fechar_jogos_salvos.emit()
