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
var _itens_iniciais_entregues: bool = false
var _joias_coletadas: int = 0
var _joias_entregues: bool = false
var _luz_lanterna_player: PointLight2D
var _modulate_ambiente: CanvasModulate
var _cor_ambiente_original: Color = Color.WHITE


func _ready() -> void:
	id_fase = "fase_2_cariri"
	quadro_retorno_id = "cariri_lampiao"
	titulo_fase = "Fase 2: Lampião e as Joias do Cariri (1924)"
	subtitulo_objetivo = "Missões na Chapada do Araripe"
	total_objetivos = 4
	ponto_seguro_stealth = Vector2(260, 740)
	mensagem_alerta_stealth = "A Polícia Volante te avistou! Espere a patrulha virar de costas e tente novamente a partir do último checkpoint."
	texto_abertura_autor = "Diário Mágico • Cariri, 1924"
	falas_abertura = PackedStringArray([
		"O quadro te trouxe à verdejante Chapada do Araripe, no Cariri cearense (1924–1926)!",
		"Fale com o olheiro perto da fogueira: cumpra os dois primeiros encargos (Mirante e Munições) e leve tudo ao Cangaceiro na entrada da Caverna ao norte!"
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

	# Atualizar entrada externa da caverna para o novo sprite recortado
	var cav_node: Node = mundo.get_node_or_null("CavernaAraripe")
	if is_instance_valid(cav_node):
		var sp_cav: Sprite2D = cav_node.get_node_or_null("Sprite2D") as Sprite2D
		var tex_ent: Texture2D = load("res://assets/fase2_cariri_novos/caverna_sprites/entrada_caverna_aberta.png") as Texture2D
		if is_instance_valid(sp_cav) and tex_ent != null:
			sp_cav.texture = tex_ent

	# Manchas de vegetação verde no chão para caracterizar a Chapada do Araripe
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

	# Props do acampamento, vegetação rica e mais morros da Chapada do Araripe
	var base_novos: String = "res://assets/fase3_patu/novos/"
	var camp_props: Array[Dictionary] = [
		{"tex": base_novos + "esteira_palha.png", "pos": Vector2(465, 815)},
		{"tex": base_novos + "rede_dobrada.png", "pos": Vector2(610, 775)},
		{"tex": base_novos + "panelas_barro.png", "pos": Vector2(545, 835)},
		{"tex": base_novos + "moringas_barro.png", "pos": Vector2(415, 760)},
		{"tex": base_novos + "malas_velhas.png", "pos": Vector2(665, 840)},
		# Morros e paredões rochosos da Chapada do Araripe
		{"tex": "res://assets/fase2_cariri/rocha_chapada.png", "pos": Vector2(180, 190), "scale": Vector2(1.5, 1.35)},
		{"tex": "res://assets/fase2_cariri/rocha_chapada.png", "pos": Vector2(490, 160), "scale": Vector2(1.6, 1.4)},
		{"tex": "res://assets/fase2_cariri/rocha_chapada.png", "pos": Vector2(1050, 150), "scale": Vector2(1.65, 1.45)},
		{"tex": "res://assets/fase2_cariri/rocha_chapada.png", "pos": Vector2(1860, 210), "scale": Vector2(1.7, 1.5)},
		{"tex": "res://assets/fase2_cariri/rocha_chapada.png", "pos": Vector2(2040, 520), "scale": Vector2(1.5, 1.35)},
		{"tex": "res://assets/fase2_cariri/rocha_chapada.png", "pos": Vector2(220, 1240), "scale": Vector2(1.55, 1.4)},
		{"tex": "res://assets/fase2_cariri/rocha_chapada.png", "pos": Vector2(1740, 1220), "scale": Vector2(1.6, 1.4)},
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
		{"tex": "res://assets/fase2_cariri_novos/veg_07.png", "pos": Vector2(840, 360)},
		{"tex": "res://assets/fase2_cariri_novos/veg_08.png", "pos": Vector2(1640, 440)},
		{"tex": "res://assets/fase2_cariri_novos/veg_09.png", "pos": Vector2(560, 1020)},
		{"tex": "res://assets/fase2_cariri_novos/veg_10.png", "pos": Vector2(1180, 980)},
		# Mata fechada e montes escondendo a trupe de Lampião no início da fase
		{"tex": "res://assets/fase4_iracema/arvore_jurema.png", "pos": Vector2(160, 520)},
		{"tex": "res://assets/fase4_iracema/arvore_jurema.png", "pos": Vector2(280, 480)},
		{"tex": "res://assets/fase4_iracema/arvore_jurema.png", "pos": Vector2(590, 470)},
		{"tex": "res://assets/fase4_iracema/palmeira_carnauba.png", "pos": Vector2(150, 740)},
		{"tex": "res://assets/fase4_iracema/palmeira_carnauba.png", "pos": Vector2(690, 620)},
		{"tex": "res://assets/fase2_cariri/rocha_chapada.png", "pos": Vector2(140, 620), "scale": Vector2(1.3, 1.2)},
		{"tex": "res://assets/fase2_cariri/rocha_chapada.png", "pos": Vector2(680, 520), "scale": Vector2(1.25, 1.15)},
		# Trupe de Lampião escondida na mata do acampamento
		{"tex": "res://assets/fase2_cariri_novos/npc_cangaceiro_02.png", "pos": Vector2(315, 595)},
		{"tex": "res://assets/fase2_cariri_novos/npc_cangaceiro_03.png", "pos": Vector2(465, 575)},
		{"tex": "res://assets/fase2_cariri_novos/npc_cangaceiro_04.png", "pos": Vector2(595, 710)},
	]
	for p: Dictionary in camp_props:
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

	# Remover excesso de policiais na Fase 2 (o bando está escondido mata a fundo)
	for pat: Node in get_tree().get_nodes_in_group("patrulha_topdown"):
		if is_instance_valid(pat):
			pat.queue_free()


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

	var base_cav: String = "res://assets/fase2_cariri_novos/caverna_sprites/"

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

	# 1. Sala da Caverna das Joias (x=3000..4050, y=100..850)
	if is_instance_valid(chao):
		var piso_cav := TextureRect.new()
		piso_cav.name = "PisoCavernaJoias"
		piso_cav.texture = load("res://assets/sidequest_quixada/chao_quixada_noite.png") as Texture2D
		piso_cav.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		piso_cav.stretch_mode = TextureRect.STRETCH_TILE
		piso_cav.position = Vector2(2960, 60)
		piso_cav.size = Vector2(1140, 840)
		piso_cav.modulate = Color(0.55, 0.5, 0.62, 1.0)
		piso_cav.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chao.add_child(piso_cav)

		# Fenda / abismo visual no centro da caverna para o parkour
		var fenda := ColorRect.new()
		fenda.color = Color(0.03, 0.02, 0.05, 0.92)
		fenda.position = Vector2(3390, 120)
		fenda.size = Vector2(210, 720)
		fenda.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fenda.z_index = 1
		chao.add_child(fenda)

		# Ponte de madeira sobre a parte norte da fenda
		var sp_ponte := Sprite2D.new()
		sp_ponte.texture = load(base_cav + "ponte_madeira_caverna.png") as Texture2D
		sp_ponte.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sp_ponte.position = Vector2(3495, 305)
		sp_ponte.z_index = 2
		chao.add_child(sp_ponte)

	# Bordas físicas da Caverna
	var bordas_cav := StaticBody2D.new()
	bordas_cav.name = "BordasCavernaJoias"
	var paredes_cav: Array[Dictionary] = [
		{"pos": Vector2(3525, 95), "size": Vector2(1100, 40)},
		{"pos": Vector2(3525, 855), "size": Vector2(1100, 40)},
		{"pos": Vector2(2995, 475), "size": Vector2(40, 800)},
		{"pos": Vector2(4055, 475), "size": Vector2(40, 800)},
	]
	for pd: Dictionary in paredes_cav:
		var c := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = pd["size"]
		c.shape = r
		c.position = pd["pos"]
		bordas_cav.add_child(c)
	add_child(bordas_cav)

	# Props da Caverna (tochas, estalagmites, cogumelos, blocos de pedra)
	var props_cav: Array[Dictionary] = [
		{"tex": "tocha_caverna.png", "pos": Vector2(3235, 395)},
		{"tex": "tocha_caverna.png", "pos": Vector2(3235, 555)},
		{"tex": "tocha_caverna.png", "pos": Vector2(3690, 315)},
		{"tex": "tocha_caverna.png", "pos": Vector2(3690, 625)},
		{"tex": "estalagmites_chao.png", "pos": Vector2(3310, 210)},
		{"tex": "estalagmites_chao.png", "pos": Vector2(3820, 210)},
		{"tex": "estalagmites_chao.png", "pos": Vector2(3860, 720)},
		{"tex": "cogumelos_caverna.png", "pos": Vector2(3240, 720)},
		{"tex": "cogumelos_caverna.png", "pos": Vector2(3675, 480)},
		{"tex": "bloco_pedra_caverna.png", "pos": Vector2(3330, 660)},
		{"tex": "bloco_pedra_caverna.png", "pos": Vector2(3940, 475)},
	]
	for pc: Dictionary in props_cav:
		var t: Texture2D = load(base_cav + String(pc["tex"])) as Texture2D
		if t != null:
			var sp := Sprite2D.new()
			sp.texture = t
			sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			sp.position = pc["pos"]
			mundo.add_child(sp)

	# Parkour de lajes instáveis sobre a parte sul da fenda da caverna!
	var tex_laje: Texture2D = load(base_cav + "bloco_pedra_caverna.png") as Texture2D
	var lajes_pos: Array[Vector2] = [
		Vector2(3440, 565),
		Vector2(3545, 565),
		Vector2(3440, 675),
		Vector2(3545, 675),
	]
	for lp: Vector2 in lajes_pos:
		var area_l := Area2D.new()
		area_l.position = lp
		var sp_l := Sprite2D.new()
		sp_l.name = "Sprite2D"
		sp_l.texture = tex_laje
		sp_l.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sp_l.scale = Vector2(0.85, 0.55)
		area_l.add_child(sp_l)
		var col_l := CollisionShape2D.new()
		var rect_l := RectangleShape2D.new()
		rect_l.size = Vector2(60, 46)
		col_l.shape = rect_l
		area_l.add_child(col_l)
		_lajes_estado[area_l] = "pronta"
		_jogador_sobre_laje[area_l] = false
		area_l.body_entered.connect(_on_laje_entered.bind(area_l))
		area_l.body_exited.connect(_on_laje_exited.bind(area_l))
		mundo.add_child(area_l)

	# 2. Mover Objetivo3_BauJoias para dentro da Caverna com o novo sprite de baú aberto!
	var bau_joias: InterativoTopDown = find_child("Objetivo3_BauJoias", true, false) as InterativoTopDown
	if is_instance_valid(bau_joias):
		bau_joias.position = Vector2(3820, 345)
		var tex_bau: Texture2D = load(base_cav + "joia_bau_aberto.png") as Texture2D
		if tex_bau != null:
			bau_joias.textura = tex_bau
			var sp_b: Sprite2D = bau_joias.get_node_or_null("Sprite2D") as Sprite2D
			if is_instance_valid(sp_b):
				sp_b.texture = tex_bau

	# Criar 2ª Joia Histórica dentro da Caverna (após o parkour de lajes ao sul!)
	var joia2: InterativoTopDown = CENA_INTERATIVO_F2.instantiate() as InterativoTopDown
	joia2.name = "Objetivo4_CoroaJoias"
	joia2.position = Vector2(3820, 625)
	joia2.id_interativo = "coroa_joias_cariri"
	joia2.nome_exibicao = "Coroa de Ouro do Cariri"
	joia2.tipo = "objetivo"
	joia2.texto_acao = "Pegar Joia"
	joia2.textura = load(base_cav + "joia_coroa_ouro.png") as Texture2D
	joia2.offset_visual = Vector2(0, -24)
	joia2.cor_brilho = Color(1.0, 0.88, 0.35, 1.0)
	joia2.autor_dialogo = "Relíquia da Caverna • 1924"
	joia2.falas_dialogo = PackedStringArray([
		"Você encontrou a Coroa de Ouro escondida após as pedras da caverna! Leve as joias de volta ao Cangaceiro na entrada!"
	])
	mundo.add_child(joia2)
	joia2.interagido.connect(_on_interativo_acionado)

	# 3. Criar Cangaceiro ao lado da Caverna (sem brilho) que recebe os 2 itens, dá a Lanterna e depois recebe as 2 joias
	var npc_lanterna: InterativoTopDown = CENA_INTERATIVO_F2.instantiate() as InterativoTopDown
	npc_lanterna.name = "NPCCangaceiroLanterna"
	npc_lanterna.position = Vector2(1415, 285)
	npc_lanterna.id_interativo = "cangaceiro_lanterna"
	npc_lanterna.nome_exibicao = "Cangaceiro da Caverna"
	npc_lanterna.tipo = "npc"
	npc_lanterna.texto_acao = "Falar / Entregar"
	npc_lanterna.textura = load("res://assets/fase2_cariri_novos/npc_cangaceiro_01.png") as Texture2D
	npc_lanterna.offset_visual = Vector2(0, -36)
	npc_lanterna.flutuar = false
	npc_lanterna.energia_luz = 0.0
	npc_lanterna.sem_brilho = true
	npc_lanterna.consumir_ao_interagir = false
	mundo.add_child(npc_lanterna)
	npc_lanterna.interagido.connect(_on_interativo_acionado)

	# Pedras sólidas da Caverna que barram o caminho e organizam o percurso interno
	var tex_pedra_cav: Texture2D = load(base_cav + "bloco_pedra_caverna.png") as Texture2D
	if tex_pedra_cav != null:
		var pedras_solidas: Array[Vector2] = [
			Vector2(3310, 415),
			Vector2(3310, 520),
			Vector2(3690, 445),
			Vector2(3690, 530),
		]
		for ps: Vector2 in pedras_solidas:
			var sb_p := StaticBody2D.new()
			sb_p.position = ps
			var sp_p := Sprite2D.new()
			sp_p.texture = tex_pedra_cav
			sp_p.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			sb_p.add_child(sp_p)
			var col_p := CollisionShape2D.new()
			var rect_p := RectangleShape2D.new()
			rect_p.size = Vector2(66, 62)
			col_p.shape = rect_p
			sb_p.add_child(col_p)
			mundo.add_child(sb_p)

	# 4. Entrada da Caverna (sem portal gigante — direto na boca da caverna!) e Saída com luz
	var entrada_cav: InterativoTopDown = CENA_INTERATIVO_F2.instantiate() as InterativoTopDown
	entrada_cav.name = "EntradaCavernaJoias"
	entrada_cav.position = Vector2(1540, 260)
	entrada_cav.id_interativo = "entrar_caverna_joias"
	entrada_cav.nome_exibicao = "Caverna das Joias"
	entrada_cav.tipo = "npc"
	entrada_cav.texto_acao = "Entrar na Caverna"
	entrada_cav.textura = null
	entrada_cav.flutuar = false
	entrada_cav.energia_luz = 0.0
	entrada_cav.sem_brilho = true
	entrada_cav.consumir_ao_interagir = false
	mundo.add_child(entrada_cav)
	entrada_cav.interagido.connect(_on_interativo_acionado)

	var saida_cav: InterativoTopDown = CENA_INTERATIVO_F2.instantiate() as InterativoTopDown
	saida_cav.name = "SaidaCavernaJoias"
	saida_cav.position = Vector2(3115, 475)
	saida_cav.id_interativo = "sair_caverna_joias"
	saida_cav.nome_exibicao = "Saída para a Chapada do Araripe"
	saida_cav.tipo = "npc"
	saida_cav.texto_acao = "Voltar à Chapada"
	saida_cav.textura = load(base_cav + "saida_caverna_luz.png") as Texture2D
	saida_cav.offset_visual = Vector2(0, -40)
	saida_cav.flutuar = false
	saida_cav.cor_brilho = Color(1.0, 0.92, 0.6, 1.0)
	saida_cav.energia_luz = 1.1
	saida_cav.consumir_ao_interagir = false
	mundo.add_child(saida_cav)
	saida_cav.interagido.connect(_on_interativo_acionado)

	# 5. PointLight2D da Lanterna no jogador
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
		if not _itens_iniciais_entregues:
			if _objetivos_concluidos < 2:
				iniciar_dialogo("Cangaceiro da Caverna", [
					"Ô, viajante! Antes de entrar na caverna, cumpra os dois primeiros encargos lá fora: dê o assobio no Mirante e traga a Caixa de Munições!",
					"Assim que resolver os dois, volte aqui pra me entregar!"
				])
			else:
				_itens_iniciais_entregues = true
				_tem_lanterna = true
				iniciar_dialogo("Cangaceiro da Caverna", [
					"Boa! Você trouxe as munições e deu o sinal no mirante! Agora escute bem: escondemos 2 joias históricas lá no fundo desta caverna.",
					"Lá dentro é um breu só e tem pedras instáveis no caminho — toma aqui esta Lanterna! Entre na caverna [ E ], pegue as 2 joias e traga pra mim!"
				])
				_atualizar_hud()
				mostrar_aviso("★ Você recebeu a Lanterna! Entre na Caverna [ E ] e pegue as 2 joias!", 4.8)
		elif not _joias_entregues:
			if _joias_coletadas >= 2 or _objetivos_concluidos >= total_objetivos:
				_joias_entregues = true
				if is_instance_valid(portal_retorno):
					portal_retorno.desbloquear_portal()
				if is_instance_valid(_sfx_fase) and SOM_VITORIA != null:
					_sfx_fase.stream = SOM_VITORIA
					_sfx_fase.play()
				iniciar_dialogo("Cangaceiro da Caverna", [
					"Arretado demais! Você resgatou as 2 joias da caverna sem se perder no escuro!",
					"O bando está seguro na Chapada do Araripe. O Portal Dourado já está aberto para você voltar ao Museu!"
				])
				_atualizar_hud()
				mostrar_aviso("★ Joias entregues! Portal de retorno ao Museu liberado [ E ]!", 5.5)
			else:
				iniciar_dialogo("Cangaceiro da Caverna", [
					"Já está com a lanterna! Entre na caverna ao lado [ E ], atravesse a ponte e as pedras instáveis e traga as 2 joias pra mim!"
				])
		else:
			iniciar_dialogo("Cangaceiro da Caverna", [
				"Serviço completo! O Portal Dourado já está aberto para você voltar ao Museu!"
			])
		return

	if item.id_interativo == "entrar_caverna_joias":
		if not _tem_lanterna:
			mostrar_aviso("Fale com o Cangaceiro ao lado da caverna [ E ] primeiro!", 4.0)
			return
		_entrar_ou_sair_caverna(true)
		return

	if item.id_interativo == "sair_caverna_joias":
		_entrar_ou_sair_caverna(false)
		return

	super._on_interativo_acionado(item)
	if item.id_interativo == "bau_joias" or item.id_interativo == "coroa_joias_cariri":
		_joias_coletadas += 1
		if _joias_coletadas >= 2:
			mostrar_aviso("★ Você pegou as 2 joias! Saia da caverna e entregue ao Cangaceiro [ E ]!", 5.0)
		_atualizar_hud()


func _verificar_conclusao_objetivos() -> void:
	if _objetivos_concluidos >= total_objetivos and not _joias_entregues:
		_atualizar_hud()
		mostrar_aviso("★ Volte pela saída da caverna e entregue as joias ao Cangaceiro [ E ]!", 5.0)


func _atualizar_hud() -> void:
	super._atualizar_hud()
	if not is_instance_valid(label_objetivo):
		return
	if _joias_entregues:
		label_objetivo.text = "Portal Liberado! Volte ao Museu com [ E ]"
	elif _objetivos_concluidos >= total_objetivos:
		label_objetivo.text = "Entregue as 2 joias ao Cangaceiro da Caverna [ E ]"
	elif _itens_iniciais_entregues:
		label_objetivo.text = "Caverna das Joias: pegue as joias (%d/2) [ E ]" % _joias_coletadas
	elif _objetivos_concluidos >= 2:
		label_objetivo.text = "Entregue os 2 itens ao Cangaceiro na Caverna [ E ]"


func _entrar_ou_sair_caverna(entrar: bool) -> void:
	if _em_transicao or not is_instance_valid(player):
		return
	_em_transicao = true
	player.bloqueado = true

	var aplicar_transicao := func() -> void:
		_na_caverna = entrar
		if entrar:
			player.global_position = Vector2(3205, 475)
			player.configurar_limites_camera(3000, 100, 4050, 850)
			if is_instance_valid(_modulate_ambiente):
				_modulate_ambiente.color = Color(0.1, 0.09, 0.14, 1.0)
			if is_instance_valid(_luz_lanterna_player):
				_luz_lanterna_player.visible = true
			mostrar_aviso("Caverna das Joias! Use a ponte e as pedras instáveis para pegar as 2 joias!", 4.2)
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
