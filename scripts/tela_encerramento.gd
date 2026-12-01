extends Control
## Tela de Encerramento e Créditos — Viagem à Terra da Luz
## Exibe o resumo da jornada do jogador, créditos da equipe e botão para voltar ao Menu Inicial.

const CENA_TITLE_SCREEN: String = "res://cenas/title_screen.tscn"

@onready var label_resumo: Label = find_child("LabelResumoJornada", true, false) as Label
@onready var btn_menu: Button = find_child("BotaoMenuInicial", true, false) as Button
@onready var fade_overlay: ColorRect = find_child("FadeTransicao", true, false) as ColorRect

var _em_transicao: bool = false


func _ready() -> void:
	_preencher_resumo_expedicao()

	if is_instance_valid(btn_menu):
		btn_menu.pressed.connect(_on_voltar_menu_pressed)
		btn_menu.grab_focus()

	if is_instance_valid(fade_overlay):
		fade_overlay.visible = true
		fade_overlay.modulate.a = 1.0
		var tween: Tween = create_tween()
		tween.tween_property(fade_overlay, "modulate:a", 0.0, 0.85).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tween.tween_callback(func() -> void:
			if is_instance_valid(fade_overlay):
				fade_overlay.visible = false
		)


func _preencher_resumo_expedicao() -> void:
	if not is_instance_valid(label_resumo):
		return

	var nome_heroi: String = "Viajante"
	var qtd_fases: int = 0
	var tempo_str: String = "00h 00m"
	var qtd_itens: int = 0
	var qtd_diario: int = 0

	var g: Node = get_node_or_null("/root/Global")
	if is_instance_valid(g):
		nome_heroi = str(g.nome_personagem)
		var fc = g.get("fases_concluidas")
		if fc is Array:
			qtd_fases = fc.size()
		if g.has_method("obter_tempo_formatado"):
			tempo_str = str(g.call("obter_tempo_formatado"))

	var inv: Node = get_node_or_null("/root/InventoryManager")
	if is_instance_valid(inv):
		if inv.has_method("obter_itens"):
			var itens: Array = inv.call("obter_itens")
			qtd_itens = maxi(0, itens.size() - 1) # descontando o Diário fixo
		if inv.has_method("obter_entradas_diario"):
			var entradas: Array = inv.call("obter_entradas_diario")
			qtd_diario = entradas.size()

	label_resumo.text = "Viajante: %s  •  Obras Concluídas: %d  •  Fragmentos na Mochila: %d\nRegistros no Diário: %d  •  Tempo de Expedição: %s" % [
		nome_heroi,
		qtd_fases,
		qtd_itens,
		qtd_diario,
		tempo_str
	]


func _unhandled_input(event: InputEvent) -> void:
	if _em_transicao:
		return
	if event.is_action_pressed("ui_cancel"):
		_on_voltar_menu_pressed()
		get_viewport().set_input_as_handled()


func _on_voltar_menu_pressed() -> void:
	if _em_transicao:
		return
	_em_transicao = true

	if is_instance_valid(fade_overlay):
		fade_overlay.visible = true
		fade_overlay.modulate.a = 0.0
		var tween: Tween = create_tween()
		tween.tween_property(fade_overlay, "modulate:a", 1.0, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		tween.tween_callback(func() -> void:
			get_tree().change_scene_to_file(CENA_TITLE_SCREEN)
		)
	else:
		get_tree().change_scene_to_file(CENA_TITLE_SCREEN)
