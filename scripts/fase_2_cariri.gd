extends FaseTopDownBase
## Fase 2: Lampião e as Joias do Cariri (1924–1926)
## Ambiente Top-Down (Stardew Valley) na Chapada do Araripe / Caatinga do Cariri.
## Baseado no STORYTELLING.pdf: olheiro/guia do bando, sinal de assobio de pássaro e coleta nas cavernas.
## Inclui patrulhas, perigos ambientais nos cactos, lajes instáveis com timing e checkpoints justos.

const VIGOR_MAX: int = 3
const COOLDOWN_DANO: float = 0.75
const FORCA_KNOCKBACK: float = 52.0
const TEMPO_TREMOR_LAJE: float = 0.8
const TEMPO_REAPARECER_LAJE: float = 3.0

const CENA_INTERATIVO_F2: PackedScene = preload("res://cenas/InterativoTopDown.tscn")

@onready var luz_fogueira: PointLight2D = find_child("LuzFogueira", true, false) as PointLight2D
var _tempo_fogueira: float = 0.0
var _vigor_atual: int = VIGOR_MAX
var _cooldown_espinhos: float = 0.0
var _checkpoints_ativados: Dictionary = {}
var _lajes_estado: Dictionary = {} # Area2D -> String ("pronta", "tremendo", "caida")
var _jogador_sobre_laje: Dictionary = {} # Area2D -> bool

var _tem_lanterna: bool = false
var _na_caverna: bool = false
var _luz_lanterna_player: PointLight2D
var _modulate_ambiente: CanvasModulate
var _cor_ambiente_original: Color = Color.WHITE


func _ready() -> void:
	id_fase = "fase_2_cariri"
	quadro_retorno_id = "cariri_lampiao"
	titulo_fase = "Fase 2: Lampião e as Joias do Cariri (1924)"
	subtitulo_objetivo = "Missões na Chapada do Araripe"
	total_objetivos = 3
	ponto_seguro_stealth = Vector2(260, 740)
	mensagem_alerta_stealth = "A Polícia Volante te avistou! Espere a patrulha virar de costas e tente novamente a partir do último checkpoint."
	texto_abertura_autor = "Diário Mágico • Cariri, 1924"
	falas_abertura = PackedStringArray([
		"O quadro te trouxe à verdejante Chapada do Araripe, no Cariri cearense (1924–1926)!",
		"Fale com o olheiro perto da fogueira, dê o sinal no mirante, pegue as munições e peça uma lanterna ao cangaceiro na entrada da Caverna para buscar as joias lá dentro!"
	])
	super._ready()
	_configurar_desafios_fase2()
	_enriquecer_ambiente_fase2()
	_configurar_caverna_das_joias()


func _enriquecer_ambiente_fase2() -> void:
	var mundo: Node = find_child("MundoYSort", true, false)
	var chao: Node = find_child("Chao", true, false)
	if not is_instance_valid(mundo):
		return

	# Manchas de vegetação verde no chão para caracterizar a Chapada do Araripe (não seca total)
	if is_instance_valid(chao):
		var tex_grama: Texture2D = load("res://assets/fase4_iracema/tile_grama_mata.png") as Texture2D
		if tex_grama != null:
			var manchas_verdes: Array[Rect2] = [
				Rect2(60, 80, 620, 420),
				Rect2(780, 120, 540, 340),
				Rect2(1420, 480, 680, 460),
				Rect2(140, 880, 720, 440),
				Rect2(1060, 960, 680, 380),
			]
			for r: Rect2 in manchas_verdes:
				var tr := TextureRect.new()
				tr.texture = tex_grama
				tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				tr.stretch_mode = TextureRect.STRETCH_TILE
				tr.position = r.position
				tr.size = r.size
				tr.modulate = Color(0.85, 0.95, 0.8, 0.55)
				tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
				tr.z_index = 1
				chao.add_child(tr)

	# Props do acampamento dos cangaceiros (perto da fogueira)
	var base_novos: String = "res://assets/fase3_patu/novos/"
	var camp_props: Array[Dictionary] = [
		{"tex": base_novos + "esteira_palha.png", "pos": Vector2(465, 815)},
		{"tex": base_novos + "rede_dobrada.png", "pos": Vector2(610, 775)},
		{"tex": base_novos + "panelas_barro.png", "pos": Vector2(545, 835)},
		{"tex": base_novos + "moringas_barro.png", "pos": Vector2(415, 760)},
		{"tex": base_novos + "malas_velhas.png", "pos": Vector2(665, 840)},
		# Vegetação rica e verde da Chapada do Araripe
		{"tex": "res://assets/fase4_iracema/arvore_jurema.png", "pos": Vector2(220, 260)},
		{"tex": "res://assets/fase4_iracema/arvore_jurema.png", "pos": Vector2(920, 220)},
		{"tex": "res://assets/fase4_iracema/arvore_jurema.png", "pos": Vector2(1890, 360)},
		{"tex": "res://assets/fase4_iracema/arvore_jurema.png", "pos": Vector2(420, 1140)},
		{"tex": "res://assets/fase4_iracema/arvore_jurema.png", "pos": Vector2(1580, 1080)},
		{"tex": "res://assets/fase4_iracema/palmeira_carnauba.png", "pos": Vector2(620, 200)},
		{"tex": "res://assets/fase4_iracema/palmeira_carnauba.png", "pos": Vector2(1280, 520)},
		{"tex": "res://assets/fase4_iracema/palmeira_carnauba.png", "pos": Vector2(1980, 720)},
		{"tex": "res://assets/fase4_iracema/palmeira_carnauba.png", "pos": Vector2(880, 1180)},
		{"tex": "res://assets/fase4_iracema/flor_jurema.png", "pos": Vector2(340, 580)},
		{"tex": "res://assets/fase4_iracema/flor_jurema.png", "pos": Vector2(1020, 760)},
		{"tex": "res://assets/fase4_iracema/flor_jurema.png", "pos": Vector2(1680, 620)},
		{"tex": "res://assets/fase2_cariri_novos/veg_01.png", "pos": Vector2(480, 440)},
		{"tex": "res://assets/fase2_cariri_novos/veg_02.png", "pos": Vector2(1180, 390)},
		{"tex": "res://assets/fase2_cariri_novos/veg_03.png", "pos": Vector2(1440, 840)},
		{"tex": "res://assets/fase2_cariri_novos/veg_04.png", "pos": Vector2(740, 960)},
		{"tex": "res://assets/fase2_cariri_novos/veg_05.png", "pos": Vector2(1320, 1120)},
		{"tex": "res://assets/fase2_cariri_novos/veg_06.png", "pos": Vector2(260, 960)},
	]
	for p: Dictionary in camp_props:
		var t: Texture2D = load(String(p["tex"])) as Texture2D
		if t != null:
			var sp := Sprite2D.new()
			sp.texture = t
			sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			sp.position = p["pos"]
			sp.offset = Vector2(0, -t.get_height() * 0.45)
			mundo.add_child(sp)


func _process(delta: float) -> void:
	# Cintilação suave na luz da fogueira do acampamento cangaceiro
	if is_instance_valid(luz_fogueira):
		_tempo_fogueira += delta
		luz_fogueira.energy = 1.25 + sin(_tempo_fogueira * 7.5) * 0.18 + cos(_tempo_fogueira * 13.0) * 0.08
	if _cooldown_espinhos > 0.0:
		_cooldown_espinhos -= delta


func _configurar_desafios_fase2() -> void:
	# 1. Conectar checkpoints justos
	var checkpoints_node: Node = get_node_or_null("Checkpoints")
	if is_instance_valid(checkpoints_node):
		for cp in checkpoints_node.get_children():
			if cp is Area2D:
				(cp as Area2D).body_entered.connect(_on_checkpoint_entered.bind(cp as Area2D))

	# 2. Conectar perigos ambientais (espinhos dos cactos)
	var mundo: Node = get_node_or_null("MundoYSort")
	if is_instance_valid(mundo):
		for filho in mundo.get_children():
			var area_espinhos: Area2D = filho.get_node_or_null("AreaEspinhos") as Area2D
			if is_instance_valid(area_espinhos):
				area_espinhos.body_entered.connect(_on_espinhos_entered.bind(area_espinhos))

	# 3. Conectar lajes rochosas instáveis (trechos de timing)
	var lajes_node: Node = get_node_or_null("LajesInstaveis")
	if is_instance_valid(lajes_node):
		for laje in lajes_node.get_children():
			if laje is Area2D:
				var a: Area2D = laje as Area2D
				_lajes_estado[a] = "pronta"
				_jogador_sobre_laje[a] = false
				a.body_entered.connect(_on_laje_entered.bind(a))
				a.body_exited.connect(_on_laje_exited.bind(a))


func _on_checkpoint_entered(body: Node2D, cp: Area2D) -> void:
	if not body.is_in_group("player"):
		return
	ponto_seguro_stealth = cp.global_position
	_vigor_atual = VIGOR_MAX
	if not _checkpoints_ativados.get(cp.name, false):
		_checkpoints_ativados[cp.name] = true
		mostrar_aviso("Ponto de controle alcançado! Progresso seguro na Chapada.", 2.4)


func _on_espinhos_entered(body: Node2D, area: Area2D) -> void:
	if _em_transicao or _dialogo_ativo or _cooldown_espinhos > 0.0:
		return
	if not body.is_in_group("player") or not is_instance_valid(player):
		return

	_cooldown_espinhos = COOLDOWN_DANO
	_vigor_atual = maxi(0, _vigor_atual - 1)
	player.aplicar_tremor_camera(5.0, 0.22)

	# Knockback suave na direção oposta ao cacto
	var dir_empurrao: Vector2 = (player.global_position - area.global_position).normalized()
	if dir_empurrao == Vector2.ZERO:
		dir_empurrao = Vector2.DOWN
	var destino_knockback: Vector2 = player.global_position + dir_empurrao * FORCA_KNOCKBACK

	var tw: Tween = create_tween().set_parallel(true)
	tw.tween_property(player, "global_position", destino_knockback, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(player, "modulate", Color(1.0, 0.45, 0.45, 1.0), 0.1)
	tw.chain().tween_property(player, "modulate", Color.WHITE, 0.18)

	if _vigor_atual <= 0:
		_enviar_ao_checkpoint("Você se feriu nos espinhos da caatinga! Retornando ao último ponto de controle.")
	else:
		mostrar_aviso("Cuidado com os espinhos do mandacaru! Vigor restante: %d/%d" % [_vigor_atual, VIGOR_MAX], 2.2)


func _on_laje_entered(body: Node2D, laje: Area2D) -> void:
	if not body.is_in_group("player"):
		return
	_jogador_sobre_laje[laje] = true

	var estado: String = str(_lajes_estado.get(laje, "pronta"))
	if estado == "caida":
		_enviar_ao_checkpoint("A pedra cedeu na fenda da Chapada! Atravesse com bom timing.")
		return
	if estado == "tremendo":
		return

	_lajes_estado[laje] = "tremendo"
	var spr: Sprite2D = laje.get_node_or_null("Sprite2D") as Sprite2D
	if is_instance_valid(spr):
		var pos_orig: Vector2 = spr.position
		var tw_tremor: Tween = create_tween()
		var passos: int = 8
		var dt: float = TEMPO_TREMOR_LAJE / float(passos)
		for i in range(passos):
			var desl_x: float = 4.0 if (i % 2 == 0) else -4.0
			tw_tremor.tween_property(spr, "position", pos_orig + Vector2(desl_x, 0.0), dt)
		tw_tremor.tween_callback(func() -> void:
			if is_instance_valid(spr):
				spr.position = pos_orig
			_derrubar_laje(laje)
		)
	else:
		get_tree().create_timer(TEMPO_TREMOR_LAJE).timeout.connect(func() -> void: _derrubar_laje(laje))


func _on_laje_exited(body: Node2D, laje: Area2D) -> void:
	if body.is_in_group("player"):
		_jogador_sobre_laje[laje] = false


func _derrubar_laje(laje: Area2D) -> void:
	if not is_instance_valid(laje):
		return
	_lajes_estado[laje] = "caida"
	var spr: Sprite2D = laje.get_node_or_null("Sprite2D") as Sprite2D
	if is_instance_valid(spr):
		var tw_queda: Tween = create_tween()
		tw_queda.tween_property(spr, "modulate:a", 0.18, 0.18)

	if bool(_jogador_sobre_laje.get(laje, false)):
		_enviar_ao_checkpoint("A laje instável desabou! Atravesse rapidamente antes que ela ceda.")

	get_tree().create_timer(TEMPO_REAPARECER_LAJE).timeout.connect(func() -> void:
		if not is_instance_valid(laje):
			return
		_lajes_estado[laje] = "pronta"
		if is_instance_valid(spr):
			var tw_volta: Tween = create_tween()
			tw_volta.tween_property(spr, "modulate:a", 1.0, 0.25)
	)


func _enviar_ao_checkpoint(mensagem: String) -> void:
	if _em_transicao or _derrota_base_ativa or not is_instance_valid(player):
		return
	_vigor_atual = VIGOR_MAX
	perder_vida_base(mensagem, "FERIDO NA CHAPADA!", mensagem)
	if _derrota_base_ativa:
		return
	player.aplicar_tremor_camera(6.0, 0.3)
	player.bloqueado = true
	var tw: Tween = create_tween()
	tw.tween_property(player, "modulate", Color(1.0, 0.4, 0.4, 1.0), 0.15)
	tw.tween_property(player, "modulate", Color.WHITE, 0.2)
	tw.tween_callback(func() -> void:
		if not _derrota_base_ativa and is_instance_valid(player):
			player.global_position = ponto_seguro_stealth
			player.bloqueado = false
	)


# ==============================================================================
# CAVERNA DAS JOIAS + CANGACEIRO DA LANTERNA
# ==============================================================================

func _configurar_caverna_das_joias() -> void:
	var mundo: Node = find_child("MundoYSort", true, false)
	var chao: Node = find_child("Chao", true, false)
	if not is_instance_valid(mundo) or CENA_INTERATIVO_F2 == null:
		return

	# Capturar CanvasModulate existente ou criar um para escurecer a caverna
	for filho: Node in get_children():
		if filho is CanvasModulate:
			_modulate_ambiente = filho as CanvasModulate
			_cor_ambiente_original = _modulate_ambiente.color
			break
	if not is_instance_valid(_modulate_ambiente):
		_modulate_ambiente = CanvasModulate.new()
		_modulate_ambiente.color = Color.WHITE
		_cor_ambiente_original = Color.WHITE
		add_child(_modulate_ambiente)

	# 1. Criar sala da Caverna das Joias (área isolada x=3000..3900, y=100..850)
	if is_instance_valid(chao):
		var piso_cav := TextureRect.new()
		piso_cav.name = "PisoCavernaJoias"
		piso_cav.texture = load("res://assets/sidequest_quixada/chao_quixada_noite.png") as Texture2D
		piso_cav.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		piso_cav.stretch_mode = TextureRect.STRETCH_TILE
		piso_cav.position = Vector2(2960, 60)
		piso_cav.size = Vector2(980, 840)
		piso_cav.modulate = Color(0.55, 0.52, 0.62, 1.0)
		piso_cav.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chao.add_child(piso_cav)

	# Bordas físicas da Caverna
	var bordas_cav := StaticBody2D.new()
	bordas_cav.name = "BordasCavernaJoias"
	var paredes_cav: Array[Dictionary] = [
		{"pos": Vector2(3450, 95), "size": Vector2(960, 40)},
		{"pos": Vector2(3450, 855), "size": Vector2(960, 40)},
		{"pos": Vector2(2995, 475), "size": Vector2(40, 800)},
		{"pos": Vector2(3905, 475), "size": Vector2(40, 800)},
	]
	for pd: Dictionary in paredes_cav:
		var c := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = pd["size"]
		c.shape = r
		c.position = pd["pos"]
		bordas_cav.add_child(c)
	add_child(bordas_cav)

	# Rochas internas decorativas formando corredor na Caverna
	var tex_rocha: Texture2D = load("res://assets/fase2_cariri/rocha_chapada.png") as Texture2D
	if tex_rocha != null:
		var rochas_cav: Array[Vector2] = [
			Vector2(3320, 260), Vector2(3340, 680),
			Vector2(3540, 380), Vector2(3560, 620),
			Vector2(3740, 250), Vector2(3760, 690),
		]
		for rc: Vector2 in rochas_cav:
			var sb_r := StaticBody2D.new()
			sb_r.position = rc
			var sp_r := Sprite2D.new()
			sp_r.texture = tex_rocha
			sp_r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			sp_r.modulate = Color(0.62, 0.6, 0.68, 1.0)
			sb_r.add_child(sp_r)
			var col_r := CollisionShape2D.new()
			var rect_r := RectangleShape2D.new()
			rect_r.size = Vector2(72, 42)
			col_r.shape = rect_r
			sb_r.add_child(col_r)
			mundo.add_child(sb_r)

	# 2. Mover o Baú de Joias para dentro da Caverna!
	var bau_joias: Node2D = find_child("Objetivo3_BauJoias", true, false) as Node2D
	if is_instance_valid(bau_joias):
		bau_joias.position = Vector2(3740, 475)

	# 3. Criar Cangaceiro ao lado da Caverna que entrega a Lanterna
	var npc_lanterna: InterativoTopDown = CENA_INTERATIVO_F2.instantiate() as InterativoTopDown
	npc_lanterna.name = "NPCCangaceiroLanterna"
	npc_lanterna.position = Vector2(1420, 285)
	npc_lanterna.id_interativo = "cangaceiro_lanterna"
	npc_lanterna.nome_exibicao = "Cangaceiro da Caverna"
	npc_lanterna.tipo = "npc"
	npc_lanterna.texto_acao = "Pedir Lanterna"
	npc_lanterna.textura = load("res://assets/fase2_cariri_novos/npc_cangaceiro_01.png") as Texture2D
	npc_lanterna.offset_visual = Vector2(0, -36)
	npc_lanterna.flutuar = false
	npc_lanterna.energia_luz = 0.0
	npc_lanterna.consumir_ao_interagir = false
	npc_lanterna.autor_dialogo = "Cangaceiro da Caverna"
	npc_lanterna.falas_dialogo = PackedStringArray([
		"Ei, viajante! As joias do Cariri estão escondidas lá no fundo desta caverna, mas lá dentro é um breu total!",
		"Toma aqui esta lanterna! Com ela você vai conseguir iluminar o caminho lá dentro. Agora aperte [ E ] na entrada da caverna para entrar!"
	])
	mundo.add_child(npc_lanterna)
	npc_lanterna.interagido.connect(_on_interativo_acionado)

	# 4. Criar Entrada da Caverna (na Chapada) e Saída da Caverna (lá dentro)
	var entrada_cav: InterativoTopDown = CENA_INTERATIVO_F2.instantiate() as InterativoTopDown
	entrada_cav.name = "EntradaCavernaJoias"
	entrada_cav.position = Vector2(1540, 275)
	entrada_cav.id_interativo = "entrar_caverna_joias"
	entrada_cav.nome_exibicao = "Entrada da Caverna das Joias"
	entrada_cav.tipo = "npc"
	entrada_cav.texto_acao = "Entrar na Caverna"
	entrada_cav.textura = load("res://assets/topdown_shared/portal_retorno.png") as Texture2D
	entrada_cav.offset_visual = Vector2(0, -24)
	entrada_cav.cor_brilho = Color(1.0, 0.82, 0.42, 1.0)
	entrada_cav.energia_luz = 0.9
	entrada_cav.consumir_ao_interagir = false
	mundo.add_child(entrada_cav)
	entrada_cav.interagido.connect(_on_interativo_acionado)

	var saida_cav: InterativoTopDown = CENA_INTERATIVO_F2.instantiate() as InterativoTopDown
	saida_cav.name = "SaidaCavernaJoias"
	saida_cav.position = Vector2(3130, 475)
	saida_cav.id_interativo = "sair_caverna_joias"
	saida_cav.nome_exibicao = "Saída para a Chapada do Araripe"
	saida_cav.tipo = "npc"
	saida_cav.texto_acao = "Voltar à Chapada"
	saida_cav.textura = load("res://assets/topdown_shared/portal_retorno.png") as Texture2D
	saida_cav.offset_visual = Vector2(0, -24)
	saida_cav.cor_brilho = Color(0.6, 0.95, 0.7, 1.0)
	saida_cav.energia_luz = 1.2
	saida_cav.consumir_ao_interagir = false
	mundo.add_child(saida_cav)
	saida_cav.interagido.connect(_on_interativo_acionado)

	# 5. Criar PointLight2D da Lanterna no jogador (desligada até entrar na caverna)
	if is_instance_valid(player):
		_luz_lanterna_player = PointLight2D.new()
		_luz_lanterna_player.name = "LuzLanternaCaverna"
		_luz_lanterna_player.position = Vector2(0, -18)
		_luz_lanterna_player.color = Color(1.0, 0.88, 0.56, 1.0)
		_luz_lanterna_player.energy = 1.65
		_luz_lanterna_player.texture_scale = 2.8
		var grad := Gradient.new()
		grad.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
		grad.colors = PackedColorArray([
			Color(1.0, 0.94, 0.72, 1.0),
			Color(1.0, 0.82, 0.45, 0.45),
			Color(1.0, 0.7, 0.25, 0.0)
		])
		var tex_luz := GradientTexture2D.new()
		tex_luz.gradient = grad
		tex_luz.width = 256
		tex_luz.height = 256
		tex_luz.fill = GradientTexture2D.FILL_RADIAL
		tex_luz.fill_from = Vector2(0.5, 0.5)
		tex_luz.fill_to = Vector2(0.5, 0.0)
		_luz_lanterna_player.texture = tex_luz
		_luz_lanterna_player.visible = false
		player.add_child(_luz_lanterna_player)


func _on_interativo_acionado(item: InterativoTopDown) -> void:
	if not is_instance_valid(item):
		return
	if item.id_interativo == "cangaceiro_lanterna":
		super._on_interativo_acionado(item)
		if not _tem_lanterna:
			_tem_lanterna = true
			mostrar_aviso("★ Você recebeu a Lanterna! Agora pode entrar na Caverna das Joias [ E ]!", 4.5)
		return
	if item.id_interativo == "entrar_caverna_joias":
		if not _tem_lanterna:
			mostrar_aviso("Está escuro demais na caverna! Fale com o cangaceiro ao lado [ E ] para pegar a lanterna!", 4.2)
			return
		_entrar_ou_sair_caverna(true)
		return
	if item.id_interativo == "sair_caverna_joias":
		_entrar_ou_sair_caverna(false)
		return
	super._on_interativo_acionado(item)


func _entrar_ou_sair_caverna(entrar: bool) -> void:
	if _em_transicao or not is_instance_valid(player):
		return
	_em_transicao = true
	player.bloqueado = true

	var aplicar_transicao := func() -> void:
		_na_caverna = entrar
		if entrar:
			player.global_position = Vector2(3200, 475)
			player.configurar_limites_camera(3000, 100, 3900, 850)
			if is_instance_valid(_modulate_ambiente):
				_modulate_ambiente.color = Color(0.08, 0.08, 0.12, 1.0)
			if is_instance_valid(_luz_lanterna_player):
				_luz_lanterna_player.visible = true
			mostrar_aviso("Você entrou na Caverna das Joias! Sua lanterna ilumina o caminho — encontre o baú!", 4.0)
		else:
			player.global_position = Vector2(1540, 325)
			player.configurar_limites_camera(0, 0, 2200, 1400)
			if is_instance_valid(_modulate_ambiente):
				_modulate_ambiente.color = _cor_ambiente_original
			if is_instance_valid(_luz_lanterna_player):
				_luz_lanterna_player.visible = false
			mostrar_aviso("Você voltou à Chapada do Araripe!", 2.6)
		player.bloqueado = false
		_em_transicao = false

	if is_instance_valid(fade_rect):
		fade_rect.visible = true
		fade_rect.color = Color(0.03, 0.02, 0.04, 0.0)
		var tw: Tween = create_tween()
		tw.tween_property(fade_rect, "color:a", 1.0, 0.35)
		tw.tween_callback(aplicar_transicao)
		tw.tween_property(fade_rect, "color:a", 0.0, 0.35)
		tw.tween_callback(func() -> void: fade_rect.visible = false)
	else:
		aplicar_transicao.call()
