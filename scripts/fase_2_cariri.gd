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

@onready var luz_fogueira: PointLight2D = find_child("LuzFogueira", true, false) as PointLight2D
var _tempo_fogueira: float = 0.0
var _vigor_atual: int = VIGOR_MAX
var _cooldown_espinhos: float = 0.0
var _checkpoints_ativados: Dictionary = {}
var _lajes_estado: Dictionary = {} # Area2D -> String ("pronta", "tremendo", "caida")
var _jogador_sobre_laje: Dictionary = {} # Area2D -> bool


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
		"O quadro te trouxe aos platôs quentes da Chapada do Araripe, no Cariri cearense (1924–1926)!",
		"Como morador do sertão que conhece a caatinga como ninguém, fale com o olheiro perto da fogueira para guiar o bando, assobiar no mirante e rastrear as munições e joias nas cavernas!"
	])
	super._ready()
	_configurar_desafios_fase2()
	_enriquecer_ambiente_fase2()


func _enriquecer_ambiente_fase2() -> void:
	var mundo: Node = find_child("MundoYSort", true, false)
	if not is_instance_valid(mundo):
		return
	var base_path: String = "res://assets/fase3_patu/novos/"
	var props: Array[Dictionary] = [
		# Acampamento dos cangaceiros (perto da fogueira)
		{"tex": "esteira_palha.png", "pos": Vector2(465, 815)},
		{"tex": "rede_dobrada.png", "pos": Vector2(610, 775)},
		{"tex": "panelas_barro.png", "pos": Vector2(545, 835)},
		{"tex": "moringas_barro.png", "pos": Vector2(415, 760)},
		{"tex": "malas_velhas.png", "pos": Vector2(665, 840)},
		# Sertão / Chapada do Araripe
		{"tex": "poco_seco.png", "pos": Vector2(1020, 790)},
		{"tex": "arvore_seca.png", "pos": Vector2(310, 420)},
		{"tex": "arvore_seca.png", "pos": Vector2(1560, 460)},
		{"tex": "mandacaru_seco.png", "pos": Vector2(880, 520)},
		{"tex": "mandacaru_seco.png", "pos": Vector2(1740, 880)},
		{"tex": "arbusto_seco.png", "pos": Vector2(740, 960)},
		{"tex": "arbusto_seco.png", "pos": Vector2(1340, 620)},
		{"tex": "capim_seco.png", "pos": Vector2(960, 980)},
		{"tex": "capim_seco.png", "pos": Vector2(1480, 920)},
		{"tex": "pedras_seca.png", "pos": Vector2(1180, 450)},
		{"tex": "pedras_seca.png", "pos": Vector2(1820, 640)},
	]
	for p: Dictionary in props:
		var t: Texture2D = load(base_path + String(p["tex"])) as Texture2D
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
	if _em_transicao or not is_instance_valid(player):
		return
	_vigor_atual = VIGOR_MAX
	player.aplicar_tremor_camera(6.0, 0.3)
	player.bloqueado = true
	var tw: Tween = create_tween()
	tw.tween_property(player, "modulate", Color(1.0, 0.4, 0.4, 1.0), 0.15)
	tw.tween_property(player, "modulate", Color.WHITE, 0.2)
	tw.tween_callback(func() -> void:
		if is_instance_valid(player):
			player.global_position = ponto_seguro_stealth
			player.bloqueado = false
	)
	mostrar_aviso(mensagem, 3.2)
