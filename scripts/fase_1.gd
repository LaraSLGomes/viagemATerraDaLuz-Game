extends FaseTopDownBase
## Fase 1: Dragão do Mar e a Greve dos Jangadeiros (Fortaleza • 1881–1884)
## - Cena de abertura viva: Dragão do Mar conversando com trabalhadores à beira-mar (balões de fala).
## - Diálogo interativo com caixinhas de pergunta para o jogador escolher ("O que aconteceu?", "Como posso ajudar?").
## - 3 Desafios em 2 etapas (Pegar → Levar/Executar):
##   1) Pegar o Comunicado Secreto e levar até os Jangadeiros no Trapiche Oeste.
##   2) Pegar a Ferramenta Náutica e sabotar as Amarras do Barco Traficante no Trapiche Leste.
##   3) Recolher Pedras na praia e jogar nos barris da Alfândega para distrair os guardas.

const FONTE_BALAO: FontFile = preload("res://assets/fonts/RevMiniPixel.ttf")

var _missao_aceita: bool = false
var _abertura_concluida: bool = false
var _item_carregado: String = "" # "", "comunicado", "ferramenta", "pedras"
var _desafios_feitos: Dictionary = {
	"comunicado": false,
	"amarras": false,
	"distracao": false,
}

@onready var npc_dragao: Node2D = find_child("NPCDragaoDoMar", true, false) as Node2D
@onready var trab_1: Node2D = find_child("TrabalhadorPorto1", true, false) as Node2D
@onready var trab_2: Node2D = find_child("TrabalhadorPorto2", true, false) as Node2D


func _ready() -> void:
	id_fase = "fase_1"
	quadro_retorno_id = "jangadeiros"
	titulo_fase = "Fase 1: Dragão do Mar • Fortaleza (1881–1884)"
	subtitulo_objetivo = "Fale com o Dragão do Mar [ E ]"
	total_objetivos = 3
	ponto_seguro_stealth = Vector2(240, 860)
	# Sem caixa de texto automática na entrada: a abertura acontece com balões de fala ao vivo!
	falas_abertura = PackedStringArray()
	super._ready()

	_definir_visibilidade_desafios(false)
	_enriquecer_ambiente_fase1()
	_iniciar_abertura_beira_mar()


func _enriquecer_ambiente_fase1() -> void:
	var mundo: Node = find_child("MundoYSort", true, false)
	if not is_instance_valid(mundo):
		return

	# Deixar apenas 1 jangada estática como referência no cais (ocultar a redundante)
	var j2: Node2D = mundo.get_node_or_null("JangadaMar2") as Node2D
	if is_instance_valid(j2):
		j2.visible = false

	# Reduzir escala da pilha de caixas no trapiche para não engolir o jogador
	var caixas: Node2D = mundo.get_node_or_null("CaixotesNorte1") as Node2D
	if is_instance_valid(caixas):
		var sp_cx: Sprite2D = caixas.get_node_or_null("Sprite2D") as Sprite2D
		if is_instance_valid(sp_cx):
			sp_cx.scale = Vector2(0.55, 0.55)

	# Jangadas em movimento maiores (0.55) estritamente na área da água (nunca sobre ponte/areia)
	var tex_jangada: Texture2D = load("res://assets/fase1_processed/jangada_costeira_mar.png") as Texture2D
	if tex_jangada != null:
		var rotas_mar: Array[Dictionary] = [
			{"ini": Vector2(180, 150), "fim": Vector2(410, 150), "dur": 5.5},
			{"ini": Vector2(1660, 165), "fim": Vector2(1940, 165), "dur": 6.2},
		]
		for rm: Dictionary in rotas_mar:
			var j := Sprite2D.new()
			j.texture = tex_jangada
			j.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			j.scale = Vector2(0.55, 0.55)
			j.position = rm["ini"]
			mundo.add_child(j)
			var tw: Tween = create_tween().set_loops()
			tw.tween_property(j, "position:x", (rm["fim"] as Vector2).x, float(rm["dur"])).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			tw.tween_property(j, "position:x", (rm["ini"] as Vector2).x, float(rm["dur"])).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			var tw_y: Tween = create_tween().set_loops()
			tw_y.tween_property(j, "position:y", (rm["ini"] as Vector2).y + 5.0, 1.5).set_trans(Tween.TRANS_SINE)
			tw_y.tween_property(j, "position:y", (rm["ini"] as Vector2).y - 5.0, 1.5).set_trans(Tween.TRANS_SINE)

	# Props portuários proporcionais ao tamanho do personagem
	var props: Array[Dictionary] = [
		{"tex": "res://assets/fase1_clean/poste_lanterna_cais.png", "pos": Vector2(480, 680), "scale": Vector2(0.5, 0.5)},
		{"tex": "res://assets/fase1_clean/poste_lanterna_cais.png", "pos": Vector2(1020, 680), "scale": Vector2(0.5, 0.5)},
		{"tex": "res://assets/fase1_clean/poste_lanterna_cais.png", "pos": Vector2(1560, 680), "scale": Vector2(0.5, 0.5)},
		{"tex": "res://assets/fase1_clean/prop_poste_amarra.png", "pos": Vector2(760, 665), "scale": Vector2(0.5, 0.5)},
		{"tex": "res://assets/fase1_clean/prop_poste_amarra.png", "pos": Vector2(1340, 665), "scale": Vector2(0.5, 0.5)},
		{"tex": "res://assets/fase3_patu/novos/sacos_mantimentos.png", "pos": Vector2(540, 735)},
		{"tex": "res://assets/fase3_patu/novos/barril_madeira.png", "pos": Vector2(820, 710)},
		{"tex": "res://assets/fase3_patu/novos/balde_madeira.png", "pos": Vector2(865, 722)},
		{"tex": "res://assets/fase3_patu/novos/sacos_mantimentos.png", "pos": Vector2(1510, 705)},
	]
	for p: Dictionary in props:
		var t: Texture2D = load(String(p["tex"])) as Texture2D
		if t != null:
			var sp := Sprite2D.new()
			sp.texture = t
			sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			sp.position = p["pos"]
			if p.has("scale"):
				sp.scale = p["scale"]
			sp.offset = Vector2(0, -t.get_height() * 0.45)
			mundo.add_child(sp)


func _iniciar_abertura_beira_mar() -> void:
	if is_instance_valid(player):
		player.bloqueado = true

	# Sequência de balões de fala entre Dragão do Mar e os trabalhadores à beira-mar
	get_tree().create_timer(0.8).timeout.connect(func() -> void:
		_mostrar_balao_sobre(npc_dragao, "Companheiros! Mais um navio negreiro chegou ao porto...", 2.4)
	)
	get_tree().create_timer(3.3).timeout.connect(func() -> void:
		_mostrar_balao_sobre(trab_1, "Não podemos deixar embarcarem nossos irmãos, Chico!", 2.3)
	)
	get_tree().create_timer(5.7).timeout.connect(func() -> void:
		_mostrar_balao_sobre(npc_dragao, "Hoje o porto de Fortaleza vai parar! Nenhuma jangada sai!", 2.5)
	)
	get_tree().create_timer(8.3).timeout.connect(func() -> void:
		_abertura_concluida = true
		if is_instance_valid(player):
			player.bloqueado = false
		mostrar_aviso("Aproxime-se do Dragão do Mar e aperte [ E ] para perguntar o que aconteceu!", 4.5)
	)


func _mostrar_balao_sobre(alvo: Node2D, texto: String, duracao: float) -> void:
	if not is_instance_valid(alvo):
		return
	var panel: PanelContainer = PanelContainer.new()
	panel.z_index = 40
	panel.position = Vector2(-130, -148)
	panel.custom_minimum_size = Vector2(260, 40)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(0.98, 0.95, 0.87, 0.96)
	sb.set_border_width_all(2)
	sb.border_color = Color(0.32, 0.2, 0.1, 1.0)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 10.0
	sb.content_margin_right = 10.0
	sb.content_margin_top = 6.0
	sb.content_margin_bottom = 6.0
	panel.add_theme_stylebox_override("panel", sb)

	var lbl: Label = Label.new()
	lbl.text = texto
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.add_theme_font_override("font", FONTE_BALAO)
	lbl.add_theme_font_size_override("font_size", 11)
	lbl.add_theme_color_override("font_color", Color(0.18, 0.12, 0.08, 1.0))
	panel.add_child(lbl)

	panel.modulate.a = 0.0
	alvo.add_child(panel)

	var tw: Tween = create_tween()
	tw.tween_property(panel, "modulate:a", 1.0, 0.22)
	tw.tween_interval(duracao)
	tw.tween_property(panel, "modulate:a", 0.0, 0.28)
	tw.tween_callback(panel.queue_free)


func _definir_visibilidade_desafios(ativo: bool) -> void:
	for nome: String in [
		"Coleta_Comunicado", "Entrega_Jangadeiros",
		"Coleta_Ferramenta", "Entrega_Amarras",
		"Coleta_Pedras", "Entrega_Alfandega"
	]:
		var no: Node2D = find_child(nome, true, false) as Node2D
		if is_instance_valid(no):
			no.visible = ativo
			if no is Area2D:
				(no as Area2D).monitoring = ativo


func _on_interativo_acionado(item: InterativoTopDown) -> void:
	if item.tipo == "portal":
		_retornar_ao_museu()
		return

	if item.id_interativo == "npc_dragao_do_mar":
		_dialogo_interativo_dragao()
		return

	if not _missao_aceita:
		mostrar_aviso("Fale primeiro com o Dragão do Mar [ E ] para descobrir como ajudar!", 3.2)
		return

	match item.id_interativo:
		# --- DESAFIO 1: COMUNICADO SECRETO (PEGAR -> LEVAR AO TRAPICHE OESTE) ---
		"coleta_comunicado":
			if _desafios_feitos["comunicado"]:
				return
			if _item_carregado != "" and _item_carregado != "comunicado":
				mostrar_aviso("Você já está carregando um item! Conclua a entrega atual primeiro.", 3.0)
				return
			_item_carregado = "comunicado"
			item.visible = false
			item.monitoring = false
			atualizar_item_carregado("Comunicado Secreto → Leve ao Trapiche Oeste")
			inspecionar_documento(
				"Comunicado Secreto dos Jangadeiros • Fortaleza, 1881",
				"\"Aos irmãos jangadeiros da praia de Fortaleza:\n\nHoje nenhum barco sairá levando pessoas escravizadas aos navios do Sul. Fechem o porto e aguardem o sinal do Dragão do Mar no cais.\n\n— No porto do Ceará não se embarcam mais escravizados!\""
			)

		"entrega_jangadeiros":
			if _desafios_feitos["comunicado"]:
				return
			if _item_carregado != "comunicado":
				mostrar_aviso("Os jangadeiros aguardam o Comunicado Secreto! Pegue-o perto do Dragão do Mar e traga até aqui.", 3.8)
				return
			_desafios_feitos["comunicado"] = true
			_item_carregado = ""
			item.concluido = true
			atualizar_item_carregado("")
			concluir_objetivo_personalizado(
				"comunicado_jangadeiros",
				"Comunicado dos Jangadeiros (1881)",
				"Mensagem secreta entregue aos jangadeiros abolicionistas convocando a paralisação do porto de Fortaleza.",
				"res://assets/ui_mochila/manifesto_1884.png"
			)
			iniciar_dialogo("Jangadeiros • Trapiche Oeste", [
				"Você entrega o Comunicado Secreto em mãos aos jangadeiros!",
				"\"Recado recebido! Vamos avisar todas as jangadas da praia: hoje ninguém embarca cativos no porto de Fortaleza!\""
			])

		# --- DESAFIO 2: SABOTAR AMARRAS (PEGAR FERRAMENTA -> SABOTAR NO TRAPICHE LESTE) ---
		"coleta_ferramenta":
			if _desafios_feitos["amarras"]:
				return
			if _item_carregado != "" and _item_carregado != "ferramenta":
				mostrar_aviso("Você já está carregando um item! Conclua a entrega atual primeiro.", 3.0)
				return
			_item_carregado = "ferramenta"
			item.visible = false
			item.monitoring = false
			atualizar_item_carregado("Ferramenta Náutica → Leve ao Trapiche Leste")
			mostrar_aviso("Você pegou a Ferramenta Náutica! Vá ao Trapiche Leste para sabotar as amarras do barco traficante!", 3.8)

		"entrega_amarras":
			if _desafios_feitos["amarras"]:
				return
			if _item_carregado != "ferramenta":
				mostrar_aviso("As cordas são grossas demais! Procure a Ferramenta Náutica perto dos barris ao sul da calçada.", 3.8)
				return
			_desafios_feitos["amarras"] = true
			_item_carregado = ""
			item.concluido = true
			atualizar_item_carregado("")
			concluir_objetivo_personalizado(
				"amarras_sabotadas",
				"Corda das Amarras Sabotadas",
				"Lembrança da sabotagem das amarras do barco traficante no Trapiche Leste de Fortaleza.",
				"res://assets/ui_mochila/chave_trapiche.png"
			)
			iniciar_dialogo("Trapiche Leste • Barco Traficante", [
				"Usando a ferramenta náutica, você corta e solta as amarras do barco dos traficantes!",
				"A embarcação se afasta do cais à deriva — o embarque ilegal foi impedido!"
			])

		# --- DESAFIO 3: DISTRAIR GUARDAS (PEGAR PEDRAS -> JOGAR NOS BARRIS DA ALFÂNDEGA) ---
		"coleta_pedras":
			if _desafios_feitos["distracao"]:
				return
			if _item_carregado != "" and _item_carregado != "pedras":
				mostrar_aviso("Você já está carregando um item! Conclua a entrega atual primeiro.", 3.0)
				return
			_item_carregado = "pedras"
			item.visible = false
			item.monitoring = false
			atualizar_item_carregado("Pedras da Praia → Jogue nos Barris ao Sul")
			mostrar_aviso("Você recolheu Pedras da Praia! Leve-as até os Barris da Alfândega ao sul para criar confusão!", 3.8)

		"entrega_alfandega":
			if _desafios_feitos["distracao"]:
				return
			if _item_carregado != "pedras":
				mostrar_aviso("Você precisa de Pedras da Praia para jogar nos barris! Procure perto dos coqueiros na areia.", 3.8)
				return
			_executar_distracao_guardas_ao_vivo(item)


func _executar_distracao_guardas_ao_vivo(item_barris: InterativoTopDown) -> void:
	var g1: Sprite2D = find_child("GuardaDistracao1", true, false) as Sprite2D
	var g2: Sprite2D = find_child("GuardaDistracao2", true, false) as Sprite2D
	var pos_barris: Vector2 = item_barris.global_position
	var orig_g1: Vector2 = g1.global_position if is_instance_valid(g1) else Vector2(1465, 1085)
	var orig_g2: Vector2 = g2.global_position if is_instance_valid(g2) else Vector2(1525, 1145)

	mostrar_aviso("CORRA!! Você jogou pedras nos barris — os guardas estão correndo pra cá! Saia antes que te vejam!", 3.2)

	if is_instance_valid(g1):
		_mostrar_balao_sobre(g1, "Ei! Que barulho foi esse nos barris?!", 2.0)
		var tw1: Tween = create_tween()
		tw1.tween_property(g1, "global_position", pos_barris + Vector2(55, -18), 2.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if is_instance_valid(g2):
		_mostrar_balao_sobre(g2, "Vamos lá ver quem tá aprontando!", 2.0)
		var tw2: Tween = create_tween()
		tw2.tween_property(g2, "global_position", pos_barris + Vector2(78, 24), 2.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	# Verifica após 2.7s se o jogador fugiu para longe dos barris antes dos guardas chegarem!
	get_tree().create_timer(2.75).timeout.connect(func() -> void:
		if _desafios_feitos["distracao"]:
			return
		var dist_fuga: float = 999.0
		if is_instance_valid(player):
			dist_fuga = player.global_position.distance_to(pos_barris)

		if dist_fuga < 175.0:
			# Guardas viram o jogador! Reseta os guardas e dá uma nova chance divertida
			if is_instance_valid(g1):
				_mostrar_balao_sobre(g1, "Ei, você aí! Te peguei!", 1.8)
				create_tween().tween_property(g1, "global_position", orig_g1, 1.2)
			if is_instance_valid(g2):
				create_tween().tween_property(g2, "global_position", orig_g2, 1.2)
			if is_instance_valid(player):
				player.global_position = Vector2(960, 860)
			mostrar_aviso("Os guardas te viram perto dos barris! Jogue as pedras novamente e CORRA logo para a calçada!", 4.2)
		else:
			# Sucesso! Jogador fugiu a tempo enquanto os guardas ficaram distraídos nos barris
			_desafios_feitos["distracao"] = true
			_item_carregado = ""
			item_barris.concluido = true
			atualizar_item_carregado("")
			if is_instance_valid(g1):
				_mostrar_balao_sobre(g1, "Ué... não tem ninguém! Só barris caídos!", 2.6)
			concluir_objetivo_personalizado(
				"distracao_alfandega",
				"Registro da Greve do Porto (1884)",
				"Com os guardas distraídos pela confusão nos barris da alfândega, o Dragão do Mar liderou o bloqueio histórico no mar.",
				"res://assets/ui_mochila/lupa_historiador.png"
			)
			mostrar_aviso("★ Perfeito! Você fugiu sem ser visto e os guardas ficaram distraídos nos barris!", 4.2)
	)


func _dialogo_interativo_dragao() -> void:
	if not _abertura_concluida:
		return

	if _objetivos_concluidos >= total_objetivos:
		iniciar_dialogo("Dragão do Mar (Chico da Matilde)", [
			"Você foi fundamental nos bastidores! A cidade inteira está em festa na praça celebrando a liberdade do Ceará — a Terra da Luz!",
			"O Portal Dourado no fim da calçada já está aberto para você voltar ao Museu."
		])
		return

	if _missao_aceita:
		var pendentes: PackedStringArray = PackedStringArray()
		if not _desafios_feitos["comunicado"]:
			pendentes.append("• Pegar o Comunicado Secreto aqui perto e levar ao Trapiche Oeste.")
		if not _desafios_feitos["amarras"]:
			pendentes.append("• Pegar a Ferramenta Náutica nos barris e sabotar as amarras no Trapiche Leste.")
		if not _desafios_feitos["distracao"]:
			pendentes.append("• Recolher Pedras perto dos coqueiros e jogar nos barris da Alfândega ao sul.")
		iniciar_dialogo("Dragão do Mar (Chico da Matilde)", [
			"Ainda temos trabalho nos bastidores do porto:\n" + "\n".join(pendentes)
		])
		return

	# Diálogo interativo em 2 escolhas para o jogador perguntar!
	exibir_escolhas_dialogo(
		"Dragão do Mar (Chico da Matilde)",
		"Ei, jovem! O clima aqui no porto de Fortaleza está bem tenso hoje...",
		[
			{
				"texto": "O que aconteceu aqui no porto?",
				"callback": _dragao_explica_o_que_aconteceu,
			}
		]
	)


func _dragao_explica_o_que_aconteceu() -> void:
	exibir_escolhas_dialogo(
		"Dragão do Mar (Chico da Matilde)",
		"Traficantes querem embarcar pessoas escravizadas nos navios para o Sul. Nós, jangadeiros, decidimos fechar o porto: \"No porto do Ceará não se embarcam mais escravizados!\"",
		[
			{
				"texto": "Como eu posso ajudar vocês?",
				"callback": _dragao_passa_desafios,
			}
		]
	)


func _dragao_passa_desafios() -> void:
	_missao_aceita = true
	subtitulo_objetivo = "Missões nos Bastidores do Porto"
	_definir_visibilidade_desafios(true)
	_atualizar_hud()
	iniciar_dialogo("Dragão do Mar (Chico da Matilde)", [
		"Precisamos de alguém ágil nos bastidores! Faça 3 ações em duas etapas (pegue o item e leve ao local):",
		"1) Pegue o Comunicado Secreto aqui ao lado e leve até os jangadeiros no Trapiche Oeste.\n2) Pegue a Ferramenta Náutica perto dos barris e sabote as amarras no Trapiche Leste.\n3) Recolha Pedras perto dos coqueiros e jogue nos barris da Alfândega ao sul para distrair os guardas!"
	])


func _verificar_conclusao_objetivos() -> void:
	super._verificar_conclusao_objetivos()
	if _objetivos_concluidos >= total_objetivos:
		get_tree().create_timer(0.4).timeout.connect(func() -> void:
			if not _dialogo_ativo:
				_exibir_festa_praca_1884()
		)


func _exibir_festa_praca_1884() -> void:
	_tocar_sinos_liberdade()
	_reunir_povo_comemorando()
	iniciar_dialogo(
		"Festa na Praça • 25 de Março de 1884",
		[
			"Sinos tocam por toda Fortaleza e Redenção! Com o comunicado entregue, as amarras sabotadas e os guardas distraídos, o porto fechou de vez!",
			"O povo toma a praça em festa: em 25 de março de 1884, o Ceará torna-se a primeira província livre do Brasil — a Terra da Luz!",
			"O Portal Dourado na calçada do porto já está aberto. Aperte [ E ] nele para voltar ao Museu com essa memória viva!"
		]
	)


func _reunir_povo_comemorando() -> void:
	var mundo: Node = find_child("MundoYSort", true, false)
	if not is_instance_valid(mundo) or not is_instance_valid(player):
		return
	var centro: Vector2 = player.global_position
	var festa_npcs: Array[Dictionary] = [
		{"tex": "res://assets/fase1_topdown/npc_dragao_do_mar.png", "off": Vector2(-95, -25), "fala": "O Ceará é livre! Viva a Terra da Luz!", "delay": 0.4},
		{"tex": "res://assets/fase1_topdown/npc_jangadeiro_lider.png", "off": Vector2(95, -25), "fala": "Nunca mais escravidão no nosso porto!", "delay": 1.6},
		{"tex": "res://assets/fase1_topdown/npc_trabalhador_1.png", "off": Vector2(-75, 65), "fala": "25 de Março de 1884! Que dia histórico!", "delay": 2.8},
		{"tex": "res://assets/fase1_topdown/npc_trabalhador_2.png", "off": Vector2(75, 65), "fala": "Obrigado, viajante! Você ajudou a libertar nossa gente!", "delay": 4.0},
	]
	for fn: Dictionary in festa_npcs:
		var t: Texture2D = load(String(fn["tex"])) as Texture2D
		if t == null:
			continue
		var sp := Sprite2D.new()
		sp.texture = t
		sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sp.position = centro + fn["off"]
		sp.flip_h = (fn["off"] as Vector2).x > 0.0
		sp.modulate.a = 0.0
		mundo.add_child(sp)
		var tw: Tween = create_tween()
		tw.tween_property(sp, "modulate:a", 1.0, 0.5)
		get_tree().create_timer(float(fn["delay"])).timeout.connect(func() -> void:
			if is_instance_valid(sp):
				_mostrar_balao_sobre(sp, String(fn["fala"]), 3.2)
		)


func _tocar_sinos_liberdade() -> void:
	var som_sino: AudioStream = load("res://audios/itens/ala_museu_liberada.ogg") as AudioStream
	var som_festa: AudioStream = load("res://audios/musica/vitoria_jingle.ogg") as AudioStream
	var toques: Array[Dictionary] = [
		{"delay": 0.0, "stream": som_sino, "pitch": 1.0, "vol": -2.0},
		{"delay": 0.65, "stream": som_sino, "pitch": 1.12, "vol": -2.0},
		{"delay": 1.3, "stream": som_festa, "pitch": 1.0, "vol": -3.0},
	]
	for t: Dictionary in toques:
		if t["stream"] == null:
			continue
		get_tree().create_timer(float(t["delay"])).timeout.connect(func() -> void:
			var p := AudioStreamPlayer.new()
			p.bus = &"efeitos"
			p.stream = t["stream"]
			p.pitch_scale = float(t["pitch"])
			p.volume_db = float(t["vol"])
			add_child(p)
			p.finished.connect(p.queue_free)
			p.play()
		)
