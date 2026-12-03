extends FaseTopDownBase
## Fase 3: Segredo do Patu (1932 — Senador Pompeu)
## Ambiente Top-Down (Stardew Valley) no Campo de Concentração do Patu durante a Seca de 1932.
## Baseado no STORYTELLING.pdf: furtividade sob cercas de arame, casarões ingleses de pedra, água limpa, remédios e fuga pelos trilhos.
##
## Mecânicas de desafio e derrota da Fase 3:
## 1. Sistema de 3 Vidas + Tela de Derrota (Game Over) com reinício rápido.
## 2. Calor da Seca / Sede: barra de hidratação que drena no campo aberto (pausa e recupera na sombra dos abrigos; Cantil enche 100% e reduz a sede).
## 3. Arame Farpado Cortante: encostar nas cercas fere o jogador (-1 vida + empurrão).
## 4. Trem de Carga nos Trilhos do Sul: aviso luminoso/sonoro antes do trem cruzar os trilhos (derrota imediata se atingir).
## 5. Holofotes Giratórios nos Casarões + 3º Guarda Patrulheiro vigiando o pátio sul.

const CENA_PATRULHA: PackedScene = preload("res://cenas/PatrulhaTopDown.tscn")
const TEX_GUARDA: Texture2D = preload("res://assets/fase3_patu/novos/policial_lanterna.png")
const FONTE_HUD: FontFile = preload("res://assets/fonts/RevMiniPixel.ttf")
const SOM_ALERTA_PATU: AudioStream = preload("res://audios/npcs/npc_alerta.ogg")

const MAX_VIDAS: int = 3
const DURACAO_INVENCIVEL: float = 1.6

# Parâmetros de Sede / Calor da Seca de 1932
const TAXA_SEDE_PADRAO: float = 1.25       # ~80s sem descanso/cantil até zerar
const TAXA_SEDE_COM_CANTIL: float = 0.65   # após pegar o Cantil de Água Limpa
const TAXA_RECUPERAR_SOMBRA: float = 16.0  # recuperação por segundo na sombra
const RAIO_SOMBRA_ABRIGO: float = 128.0

# Parâmetros do Trem nos Trilhos (y = 1210..1274)
const TRILHOS_Y_CENTRO: float = 1242.0
const TRILHOS_INTERVALO_INICIAL: float = 7.5
const TRILHOS_INTERVALO: float = 11.5
const TRILHOS_TEMPO_AVISO: float = 2.8
const TREM_VELOCIDADE: float = 860.0

var _vidas_atuais: int = MAX_VIDAS
var _hidratacao: float = 100.0
var _tem_cantil: bool = false
var _na_sombra: bool = false
var _aviso_sede_enviado: bool = false
var _invencivel_ate: float = 0.0
var _derrota_ativa: bool = false
var _tempo_fase: float = 0.0
var _recursos_entregues: bool = false

# Estado do trem nos trilhos
var _estado_trem: String = "espera" # "espera" | "aviso" | "passando"
var _timer_trem: float = TRILHOS_INTERVALO_INICIAL
var _direcao_trem: int = 1 # 1 = esquerda->direita, -1 = direita->esquerda
var _aviso_trem_visual: ColorRect
var _trem_node: Area2D
var _trem_visual: Node2D
var _trem_fumaca: CPUParticles2D

# Perigos criados proceduralmente
var _areas_arame: Array[Area2D] = []
var _holofotes: Array[Dictionary] = []
var _pontos_sombra: Array[Vector2] = []

# HUD específica da Fase 3 e Tela de Derrota
var _layer_desafio: CanvasLayer
var _label_vidas: Label
var _pips_vida: Array[Panel] = []
var _style_pip_ativo: StyleBoxFlat
var _style_pip_vazio: StyleBoxFlat
var _ultimas_vidas_hud: int = -1
var _label_sede: Label
var _barra_sede: ProgressBar
var _label_trilhos: Label
var _vinheta_calor: ColorRect
var _painel_derrota: Control
var _label_titulo_derrota: Label
var _label_motivo_derrota: Label
var _sfx_perigo: AudioStreamPlayer


func _ready() -> void:
	id_fase = "fase_3_patu"
	quadro_retorno_id = "seca_patu_1932"
	titulo_fase = "Fase 3: O Segredo do Patu (1932)"
	subtitulo_objetivo = "Resgate e Fuga em Senador Pompeu"
	total_objetivos = 3
	ponto_seguro_stealth = Vector2(240, 1020)
	mensagem_alerta_stealth = "Um guarda iluminou o caminho! Você perdeu 1 vida — espere a lanterna passar!"
	texto_abertura_autor = "Diário Mágico • Senador Pompeu, 1932"
	falas_abertura = PackedStringArray([
		"Ano de 1932. Você está dentro do Campo de Concentração do Patu, cercado por arame farpado, guardas e holofotes durante a grande seca.",
		"Converse com os retirantes [ E ] e escape pela brecha na cerca ao norte para buscar Água Limpa, Remédios e Comida para o pessoal aqui dentro!",
		"Cuidado redobrado: evite os policiais, os holofotes, o arame farpado e o trem nos trilhos ao sul — você tem 3 vidas e precisa descansar nas sombras!"
	])
	usar_sistema_vidas_padrao = false
	super._ready()

	_sfx_perigo = AudioStreamPlayer.new()
	_sfx_perigo.bus = &"efeitos"
	add_child(_sfx_perigo)

	_garantir_limites_mapa_e_chao()
	_enriquecer_ambiente_fase3()
	_ajustar_guardas_e_criar_reforco()
	_configurar_arame_farpado()
	_configurar_zonas_de_sombra()
	_configurar_holofotes_casaroes()
	_configurar_trem_trilhos()
	_criar_hud_sobrevivencia_e_derrota()
	_atualizar_hud_sobrevivencia()


func _esta_pausado_fase3() -> bool:
	if _derrota_ativa or _em_transicao or _dialogo_ativo or _documento_aberto:
		return true
	if is_instance_valid(options_menu) and options_menu.visible:
		return true
	var inv: Node = get_node_or_null("/root/InventoryManager")
	if is_instance_valid(inv) and inv.has_method("esta_aberta") and bool(inv.call("esta_aberta")):
		return true
	return false


func _unhandled_input(event: InputEvent) -> void:
	if _derrota_ativa:
		if event is InputEventKey and event.is_pressed() and not event.is_echo():
			var k: InputEventKey = event as InputEventKey
			if k.keycode == KEY_R or k.physical_keycode == KEY_R or event.is_action_pressed("ui_accept"):
				_reiniciar_fase()
				get_viewport().set_input_as_handled()
				return
		return
	super._unhandled_input(event)


func _process(delta: float) -> void:
	if _derrota_ativa:
		if is_instance_valid(player):
			player.bloqueado = true
		return

	if _esta_pausado_fase3():
		return

	_tempo_fase += delta
	_atualizar_invencibilidade_visual()
	_atualizar_sede(delta)
	_atualizar_holofotes(delta)
	_atualizar_trem(delta)
	_checar_colisoes_continuas()
	_atualizar_hud_sobrevivencia()


# ==============================================================================
# 0. GARANTIR CHÃO E LIMITES DE CÂMERA (SEM BORDAS CINZAS)
# ==============================================================================

func _garantir_limites_mapa_e_chao() -> void:
	var chao: Node2D = find_child("Chao", true, false) as Node2D
	if is_instance_valid(chao):
		chao.position = Vector2.ZERO

	var limites: Node2D = find_child("LimitesMapa", true, false) as Node2D
	if is_instance_valid(limites):
		limites.position = Vector2.ZERO

	var terra: Control = find_child("TerraSeca", true, false) as Control
	if is_instance_valid(terra):
		terra.offset_left = -64.0
		terra.offset_top = -64.0
		terra.offset_right = 2264.0
		terra.offset_bottom = 1464.0

	var trilhos: Control = find_child("TrilhosFerroSul", true, false) as Control
	if is_instance_valid(trilhos):
		trilhos.offset_left = -64.0
		trilhos.offset_right = 2264.0

	if is_instance_valid(player):
		player.configurar_limites_camera(0, 0, 2200, 1400)


func _enriquecer_ambiente_fase3() -> void:
	var mundo: Node = find_child("MundoYSort", true, false)
	var chao: Node = find_child("Chao", true, false)
	if not is_instance_valid(mundo):
		return

	var base_path: String = "res://assets/fase3_patu/novos/"

	# Itens no chão (z_index baixo dentro de Chao) — 4 paredes do galpão, esteiras e cerca arrombada
	if is_instance_valid(chao):
		var paredes_galpao: Array[Rect2] = [
			Rect2(62, 767, 14, 376),   # Parede Oeste (esquerda)
			Rect2(628, 767, 14, 376),  # Parede Leste (direita)
			Rect2(62, 767, 298, 12),   # Parede Norte esquerda (deixa o buraquinho no meio!)
			Rect2(480, 767, 162, 12),  # Parede Norte direita
			Rect2(62, 1131, 580, 12),  # Parede Sul (fundo)
		]
		for pr: Rect2 in paredes_galpao:
			var muro := ColorRect.new()
			muro.position = pr.position
			muro.size = pr.size
			muro.color = Color(0.24, 0.15, 0.1, 1.0)
			muro.mouse_filter = Control.MOUSE_FILTER_IGNORE
			muro.z_index = 2
			chao.add_child(muro)

		var chao_props: Array[Dictionary] = [
			{"tex": "esteira_palha.png", "pos": Vector2(215, 955), "z": 2},
			{"tex": "esteira_palha.png", "pos": Vector2(360, 1025), "z": 2},
			{"tex": "rede_dobrada.png", "pos": Vector2(495, 955), "z": 2},
			{"tex": "cerca_arame_quebrada.png", "pos": Vector2(420, 751), "z": 3},
		]
		for p: Dictionary in chao_props:
			var t: Texture2D = load(base_path + String(p["tex"])) as Texture2D
			if t != null:
				var sp := Sprite2D.new()
				sp.texture = t
				sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				sp.position = p["pos"]
				sp.z_index = int(p["z"])
				chao.add_child(sp)

	# Ocultar caixotes/barris que estavam formando a lateral do galpão (substituídos pelas paredes reais)
	for nome_antigo: String in ["GalpaoBarricadaLeste1", "GalpaoBarricadaLeste2", "GalpaoBarricadaLeste3", "GalpaoBarricadaLeste4", "GalpaoCaixotesCanto", "GalpaoBarrisCanto"]:
		var no_ant: Node2D = mundo.get_node_or_null(nome_antigo) as Node2D
		if is_instance_valid(no_ant):
			no_ant.visible = false

	# Mover os 3 recursos coletáveis para perto das torres de vigia e guardas (furtividade real!)
	var obj_agua: Node2D = mundo.get_node_or_null("Objetivo1_AguaLimpa") as Node2D
	if is_instance_valid(obj_agua):
		obj_agua.position = Vector2(920, 445)
	var obj_rem: Node2D = mundo.get_node_or_null("Objetivo2_CaixaRemedios") as Node2D
	if is_instance_valid(obj_rem):
		obj_rem.position = Vector2(1380, 480)
	var obj_com: Node2D = mundo.get_node_or_null("Objetivo3_ComidaMantimentos") as Node2D
	if is_instance_valid(obj_com):
		obj_com.position = Vector2(1610, 445)

	# Paredes modulares de tijolo/taipa no topo e pilares/paredes laterais nos dois lados do Galpão!
	var tex_taipa: Texture2D = load(base_path + "parede_tijolo_galpao.png") as Texture2D
	if tex_taipa != null:
		var paredes_topo: Array[Vector2] = [Vector2(150, 760), Vector2(290, 760), Vector2(555, 760)]
		for pt: Vector2 in paredes_topo:
			var sp_p := Sprite2D.new()
			sp_p.texture = tex_taipa
			sp_p.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			sp_p.scale = Vector2(0.92, 0.65)
			sp_p.position = pt
			mundo.add_child(sp_p)

	var tex_pilar: Texture2D = load(base_path + "pilar_lateral_galpao.png") as Texture2D
	if tex_pilar != null:
		for lado_x: float in [68.0, 634.0]:
			for py: float in [835.0, 940.0, 1045.0, 1120.0]:
				var sb_lat := StaticBody2D.new()
				sb_lat.position = Vector2(lado_x, py)
				var sp_lat := Sprite2D.new()
				sp_lat.texture = tex_pilar
				sp_lat.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				sp_lat.position = Vector2(0, -40)
				sb_lat.add_child(sp_lat)
				var col_lat := CollisionShape2D.new()
				var rect_lat := RectangleShape2D.new()
				rect_lat.size = Vector2(24, 105)
				col_lat.shape = rect_lat
				sb_lat.add_child(col_lat)
				mundo.add_child(sb_lat)

	# Props e estruturas com Y-Sort em MundoYSort (organizados por zona narrativa)
	var mundo_props: Array[Dictionary] = [
		# 14 Retirantes ÚNICOS abrigados dentro do galpão (sem duplicados!)
		{"tex": "retirante_v01.png", "pos": Vector2(140, 880)},
		{"tex": "retirante_v02.png", "pos": Vector2(215, 860)},
		{"tex": "retirante_v03.png", "pos": Vector2(310, 895)},
		{"tex": "retirante_v04.png", "pos": Vector2(390, 910)},
		{"tex": "retirante_v05.png", "pos": Vector2(175, 985)},
		{"tex": "retirante_v06.png", "pos": Vector2(265, 965)},
		{"tex": "retirante_v07.png", "pos": Vector2(470, 910)},
		{"tex": "retirante_v08.png", "pos": Vector2(560, 875)},
		{"tex": "retirante_v09.png", "pos": Vector2(550, 970)},
		{"tex": "retirante_v10.png", "pos": Vector2(235, 1055)},
		{"tex": "retirante_v11.png", "pos": Vector2(465, 1010)},
		{"tex": "retirante_v12.png", "pos": Vector2(145, 1050)},
		{"tex": "retirante_v13.png", "pos": Vector2(355, 1065)},
		{"tex": "retirante_v14.png", "pos": Vector2(555, 1050)},
		# Itens do abrigo improvisado dentro do galpão (alinhados nos cantos)
		{"tex": "malas_velhas.png", "pos": Vector2(165, 1080)},
		{"tex": "panelas_barro.png", "pos": Vector2(310, 1085)},
		{"tex": "moringas_barro.png", "pos": Vector2(465, 1085)},
		{"tex": "balde_madeira.png", "pos": Vector2(565, 1065)},
		# Torres de vigia dos policiais perto dos holofotes
		{"tex": "torre_vigia.png", "pos": Vector2(920, 310)},
		{"tex": "torre_vigia.png", "pos": Vector2(1560, 310)},
		# Placas da Estação Senador Pompeu e do Campo 1932
		{"tex": "placa_campo_1932.png", "pos": Vector2(720, 685)},
		{"tex": "placa_estacao.png", "pos": Vector2(1745, 1140)},
		# Poço seco e barris no pátio
		{"tex": "poco_seco.png", "pos": Vector2(1015, 875)},
		{"tex": "barril_madeira.png", "pos": Vector2(955, 895)},
		{"tex": "sacos_mantimentos.png", "pos": Vector2(1740, 440)},
		# Vegetação de seca e pedras nas bordas (sem atrapalhar o caminho)
		{"tex": "arvore_seca.png", "pos": Vector2(190, 420)},
		{"tex": "arvore_seca.png", "pos": Vector2(2020, 620)},
		{"tex": "mandacaru_seco.png", "pos": Vector2(860, 465)},
		{"tex": "mandacaru_seco.png", "pos": Vector2(1690, 890)},
		{"tex": "arbusto_seco.png", "pos": Vector2(1135, 635)},
		{"tex": "capim_seco.png", "pos": Vector2(745, 960)},
		{"tex": "capim_seco.png", "pos": Vector2(1890, 965)},
		{"tex": "pedras_seca.png", "pos": Vector2(260, 630)},
		{"tex": "pedras_seca.png", "pos": Vector2(1435, 480)},
	]
	for p: Dictionary in mundo_props:
		var t: Texture2D = load(base_path + String(p["tex"])) as Texture2D
		if t != null:
			var sp := Sprite2D.new()
			sp.texture = t
			sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			sp.position = p["pos"]
			sp.offset = Vector2(0, -t.get_height() * 0.45)
			mundo.add_child(sp)

	# Mais cercas de arame farpado organizadas pelo campo (viram cercas cortantes automaticamente)
	var tex_cerca: Texture2D = load(base_path + "cerca_arame_nova.png") as Texture2D
	if tex_cerca != null:
		var cercas_extras: Array[Vector2] = [
			Vector2(1780, 740),
			Vector2(1930, 740),
			Vector2(2080, 740),
			Vector2(1030, 1140),
			Vector2(1180, 1140),
			Vector2(1570, 1140),
			Vector2(920, 510),
			Vector2(1560, 510),
		]
		var idx: int = 1
		for cp: Vector2 in cercas_extras:
			var sb_c := StaticBody2D.new()
			sb_c.name = "CercaExtra%d" % idx
			sb_c.position = cp
			var sp_c := Sprite2D.new()
			sp_c.texture = tex_cerca
			sp_c.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			sp_c.position = Vector2(0, -24)
			sb_c.add_child(sp_c)
			var col_c := CollisionShape2D.new()
			var rect_c := RectangleShape2D.new()
			rect_c.size = Vector2(138, 24)
			col_c.shape = rect_c
			col_c.position = Vector2(0, -8)
			sb_c.add_child(col_c)
			mundo.add_child(sb_c)
			idx += 1


# ==============================================================================
# 1. REFORÇO DE GUARDAS
# ==============================================================================

func _ajustar_guardas_e_criar_reforco() -> void:
	var mundo: Node = find_child("MundoYSort", true, false)
	if not is_instance_valid(mundo):
		return

	var g1: PatrulhaTopDown = mundo.get_node_or_null("GuardaPatrulha1") as PatrulhaTopDown
	if is_instance_valid(g1):
		g1.velocidade = 122.0
		g1.tempo_pausa_ponto = 0.75

	var g2: PatrulhaTopDown = mundo.get_node_or_null("GuardaPatrulha2") as PatrulhaTopDown
	if is_instance_valid(g2):
		g2.velocidade = 128.0
		g2.tempo_pausa_ponto = 0.7

	# 3º Guarda patrulhando o pátio sul entre as cercas e o caminho para o portal
	if CENA_PATRULHA != null and not is_instance_valid(mundo.get_node_or_null("GuardaPatrulha3")):
		var g3: PatrulhaTopDown = CENA_PATRULHA.instantiate() as PatrulhaTopDown
		if is_instance_valid(g3):
			g3.name = "GuardaPatrulha3"
			g3.position = Vector2(960, 955)
			g3.textura_guarda = TEX_GUARDA
			g3.velocidade = 116.0
			g3.tempo_pausa_ponto = 0.85
			g3.pontos_patrulha = PackedVector2Array([
				Vector2(0, 0),
				Vector2(660, 0),
				Vector2(660, 115),
				Vector2(0, 115)
			])
			mundo.add_child(g3)
			if not g3.jogador_detectado.is_connected(_on_jogador_detectado):
				g3.jogador_detectado.connect(_on_jogador_detectado)


# ==============================================================================
# 2. ARAME FARPADO CORTANTE
# ==============================================================================

func _configurar_arame_farpado() -> void:
	var mundo: Node = find_child("MundoYSort", true, false)
	if not is_instance_valid(mundo):
		return

	for filho: Node in mundo.get_children():
		if filho is StaticBody2D and filho.name.begins_with("Cerca"):
			var area := Area2D.new()
			area.name = "AreaArameFarpado"
			area.monitoring = true
			area.monitorable = false

			var col := CollisionShape2D.new()
			var rect := RectangleShape2D.new()
			# Ligeiramente maior que a colisão estática (138x24) para disparar ao encostar, preservando as aberturas
			rect.size = Vector2(144, 34)
			col.shape = rect
			col.position = Vector2(0, -8)
			area.add_child(col)

			# Pequena marcação metálica/vermelha sutil de perigo nas pontas do arame
			var brilho := Polygon2D.new()
			brilho.z_index = 1
			brilho.color = Color(0.95, 0.35, 0.25, 0.28)
			brilho.polygon = PackedVector2Array([
				Vector2(-68, -26),
				Vector2(68, -26),
				Vector2(68, -22),
				Vector2(-68, -22)
			])
			area.add_child(brilho)

			filho.add_child(area)
			area.body_entered.connect(_on_arame_tocado.bind(area))
			_areas_arame.append(area)


func _on_arame_tocado(body: Node2D, area: Area2D) -> void:
	if _esta_pausado_fase3():
		return
	if body == player or body.is_in_group("player"):
		_aplicar_dano_arame(area.global_position)


func _aplicar_dano_arame(pos_cerca: Vector2) -> void:
	if _esta_invencivel() or _derrota_ativa:
		return

	_invencivel_ate = _tempo_fase + DURACAO_INVENCIVEL
	_vidas_atuais -= 1
	_tocar_sfx_perigo(1.22)

	if is_instance_valid(player):
		player.aplicar_tremor_camera(6.5, 0.28)
		var empurrao: Vector2 = (player.global_position - pos_cerca)
		if empurrao.length() < 1.0:
			empurrao = Vector2(0, 1)
		else:
			empurrao = empurrao.normalized()
		player.move_and_collide(empurrao * 34.0)
		var tw: Tween = create_tween()
		tw.tween_property(player, "modulate", Color(1.0, 0.3, 0.3, 1.0), 0.12)
		tw.tween_property(player, "modulate", Color.WHITE, 0.18)

	_atualizar_hud_sobrevivencia()

	if _vidas_atuais <= 0:
		_acionar_derrota(
			"FERIDO NO ARAME FARPADO!",
			"Você se cortou demais nas cercas do Campo do Patu. Passe com calma apenas pelas aberturas entre as cercas!"
		)
	else:
		mostrar_aviso("Ai! O arame farpado te cortou! (-1 vida • Restam %d/%d)" % [_vidas_atuais, MAX_VIDAS], 3.2)


# ==============================================================================
# 3. CALOR DA SECA / SEDE E ZONAS DE SOMBRA
# ==============================================================================

func _configurar_zonas_de_sombra() -> void:
	_pontos_sombra.clear()

	# Zonas de sombra coerentes com o campo cercado e os casarões de pedra
	var sombras_mapa: Array[Dictionary] = [
		{"pos": Vector2(340, 990), "raio": RAIO_SOMBRA_ABRIGO, "legenda": "Sombra do Campo"},
		{"pos": Vector2(1260, 355), "raio": 115.0, "legenda": "Sombra do Casarão"},
		{"pos": Vector2(1500, 885), "raio": 105.0, "legenda": "Sombra Fresca"},
	]
	for s: Dictionary in sombras_mapa:
		var pos_s: Vector2 = s["pos"]
		_pontos_sombra.append(pos_s)
		_criar_visual_sombra(pos_s, float(s["raio"]), String(s["legenda"]))

	# Marcador discreto no buraquinho entre as cercas ao norte do galpão
	var chao: Node = find_child("Chao", true, false)
	var pai: Node = chao if is_instance_valid(chao) else self
	var marcador_brecha := Label.new()
	marcador_brecha.text = "BURAQUINHO NA CERCA ↑"
	marcador_brecha.position = Vector2(332, 756)
	marcador_brecha.size = Vector2(176, 20)
	marcador_brecha.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	marcador_brecha.z_index = 3
	marcador_brecha.add_theme_font_override("font", FONTE_HUD)
	marcador_brecha.add_theme_font_size_override("font_size", 10)
	marcador_brecha.add_theme_color_override("font_color", Color(1.0, 0.9, 0.55, 0.88))
	marcador_brecha.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	marcador_brecha.add_theme_constant_override("shadow_offset_x", 1)
	marcador_brecha.add_theme_constant_override("shadow_offset_y", 1)
	pai.add_child(marcador_brecha)


func _criar_visual_sombra(pos: Vector2, raio: float, legenda: String) -> void:
	var chao: Node = find_child("Chao", true, false)
	var pai: Node = chao if is_instance_valid(chao) else self

	var marcador := Node2D.new()
	marcador.position = pos
	marcador.z_index = 2

	var poly := Polygon2D.new()
	var pts := PackedVector2Array()
	var lados: int = 24
	for i: int in range(lados):
		var ang: float = (TAU * float(i)) / float(lados)
		pts.append(Vector2(cos(ang) * raio * 0.85, sin(ang) * raio * 0.58))
	poly.polygon = pts
	poly.color = Color(0.18, 0.42, 0.52, 0.22)
	marcador.add_child(poly)

	var lbl := Label.new()
	lbl.text = legenda
	lbl.position = Vector2(-68, 22)
	lbl.size = Vector2(136, 20)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_override("font", FONTE_HUD)
	lbl.add_theme_font_size_override("font_size", 10)
	lbl.add_theme_color_override("font_color", Color(0.75, 0.94, 1.0, 0.78))
	lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	lbl.add_theme_constant_override("shadow_offset_x", 1)
	lbl.add_theme_constant_override("shadow_offset_y", 1)
	marcador.add_child(lbl)

	pai.add_child(marcador)


func _atualizar_sede(delta: float) -> void:
	if not is_instance_valid(player):
		return

	_na_sombra = false
	for centro: Vector2 in _pontos_sombra:
		if player.global_position.distance_to(centro) <= RAIO_SOMBRA_ABRIGO:
			_na_sombra = true
			break

	if _na_sombra:
		_hidratacao = minf(100.0, _hidratacao + TAXA_RECUPERAR_SOMBRA * delta)
		if _hidratacao > 35.0:
			_aviso_sede_enviado = false
	else:
		var taxa: float = TAXA_SEDE_COM_CANTIL if _tem_cantil else TAXA_SEDE_PADRAO
		_hidratacao = maxf(0.0, _hidratacao - taxa * delta)

	if is_instance_valid(_vinheta_calor):
		if _hidratacao < 30.0:
			var intensidade: float = clampf((30.0 - _hidratacao) / 30.0, 0.0, 1.0)
			var pulso: float = 0.5 + 0.5 * sin(_tempo_fase * 6.0)
			_vinheta_calor.visible = true
			_vinheta_calor.color = Color(0.85, 0.22, 0.08, 0.10 + intensidade * (0.14 + pulso * 0.12))
		else:
			_vinheta_calor.visible = false

	if _hidratacao <= 25.0 and not _aviso_sede_enviado:
		_aviso_sede_enviado = true
		mostrar_aviso("Sede crítica! Volte para a sombra de um abrigo ou pegue o Cantil de Água Limpa!", 3.8)

	if _hidratacao <= 0.0:
		_acionar_derrota(
			"DESMAIOU NA SECA!",
			"O calor intenso da seca de 1932 esgotou suas forças. Descanse na sombra dos abrigos e pegue o Cantil de Água Limpa!"
		)


# ==============================================================================
# 4. HOLOFOTES GIRATÓRIOS DOS CASARÕES
# ==============================================================================

func _configurar_holofotes_casaroes() -> void:
	var mundo: Node = find_child("MundoYSort", true, false)
	if not is_instance_valid(mundo):
		return

	# Dois holofotes de vigia varrendo a área entre os Casarões Ingleses
	var configs: Array[Dictionary] = [
		{"nome": "HolofoteVigia1", "pos": Vector2(910, 325), "base": PI * 0.5, "amp": 0.72, "vel": 1.35, "fase": 0.0},
		{"nome": "HolofoteVigia2", "pos": Vector2(1545, 325), "base": PI * 0.5, "amp": 0.68, "vel": 1.55, "fase": 1.9},
	]

	for cfg: Dictionary in configs:
		var pivot := Node2D.new()
		pivot.name = str(cfg["nome"])
		pivot.position = cfg["pos"] as Vector2
		pivot.z_index = 2

		# Poste/torre simples do holofote
		var base_torre := Polygon2D.new()
		base_torre.color = Color(0.22, 0.2, 0.18, 1.0)
		base_torre.polygon = PackedVector2Array([
			Vector2(-10, -10), Vector2(10, -10), Vector2(12, 10), Vector2(-12, 10)
		])
		pivot.add_child(base_torre)

		var braco := Node2D.new()
		braco.name = "BracoLuz"
		pivot.add_child(braco)

		var cone := Polygon2D.new()
		cone.z_index = -1
		cone.color = Color(1.0, 0.84, 0.32, 0.26)
		cone.polygon = PackedVector2Array([
			Vector2(0, 0),
			Vector2(265, -72),
			Vector2(288, 0),
			Vector2(265, 72)
		])
		braco.add_child(cone)

		var luz := PointLight2D.new()
		luz.position = Vector2(145, 0)
		luz.color = Color(1.0, 0.88, 0.48, 1.0)
		luz.energy = 0.9
		luz.texture = _criar_textura_luz_radial(128)
		luz.texture_scale = 2.4
		braco.add_child(luz)

		var area := Area2D.new()
		area.monitoring = true
		area.monitorable = false
		var col := CollisionPolygon2D.new()
		col.polygon = PackedVector2Array([
			Vector2(18, -10),
			Vector2(252, -62),
			Vector2(274, 0),
			Vector2(252, 62),
			Vector2(18, 10)
		])
		area.add_child(col)
		braco.add_child(area)

		area.body_entered.connect(_on_holofote_detectou.bind(cone))
		mundo.add_child(pivot)

		_holofotes.append({
			"braco": braco,
			"area": area,
			"cone": cone,
			"base": float(cfg["base"]),
			"amp": float(cfg["amp"]),
			"vel": float(cfg["vel"]),
			"fase": float(cfg["fase"]),
		})


func _atualizar_holofotes(_delta: float) -> void:
	for h: Dictionary in _holofotes:
		var braco: Node2D = h["braco"] as Node2D
		if is_instance_valid(braco):
			var ang: float = float(h["base"]) + sin(_tempo_fase * float(h["vel"]) + float(h["fase"])) * float(h["amp"])
			braco.rotation = ang


func _on_holofote_detectou(body: Node2D, cone: Polygon2D) -> void:
	if _esta_pausado_fase3():
		return
	if body == player or body.is_in_group("player"):
		_acionar_dano_holofote(cone)


func _acionar_dano_holofote(cone: Polygon2D) -> void:
	if _esta_invencivel() or _derrota_ativa:
		return
	if is_instance_valid(cone):
		cone.color = Color(1.0, 0.22, 0.18, 0.5)
		var tw: Tween = create_tween()
		tw.tween_property(cone, "color", Color(1.0, 0.84, 0.32, 0.26), 0.9)
	_sofrer_captura_stealth(
		"O holofote do casarão te iluminou! Espere o feixe de luz girar antes de cruzar.",
		"DESCOBERTO PELO HOLOFOTE!",
		"Os holofotes de vigia dos Casarões Ingleses entregaram sua posição aos guardas!"
	)


# ==============================================================================
# 5. TREM DE CARGA NOS TRILHOS DO SUL
# ==============================================================================

func _configurar_trem_trilhos() -> void:
	# Faixa de alerta vermelho piscante sobre os trilhos (y = 1210..1274)
	var chao: Node = find_child("Chao", true, false)
	var pai_alerta: Node = chao if is_instance_valid(chao) else self

	_aviso_trem_visual = ColorRect.new()
	_aviso_trem_visual.name = "AlertaTrilhosTrem"
	_aviso_trem_visual.position = Vector2(0, 1206)
	_aviso_trem_visual.size = Vector2(2200, 72)
	_aviso_trem_visual.color = Color(1.0, 0.2, 0.12, 0.0)
	_aviso_trem_visual.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_aviso_trem_visual.z_index = 4
	_aviso_trem_visual.visible = false
	pai_alerta.add_child(_aviso_trem_visual)

	# Locomotiva + Vagão procedural nos trilhos
	var mundo: Node = find_child("MundoYSort", true, false)
	var pai_trem: Node = mundo if is_instance_valid(mundo) else self

	_trem_node = Area2D.new()
	_trem_node.name = "TremCargaPatu"
	_trem_node.position = Vector2(-420, TRILHOS_Y_CENTRO)
	_trem_node.z_index = 6
	_trem_node.visible = false
	_trem_node.monitoring = false

	_trem_visual = Node2D.new()
	_trem_visual.name = "VisualTrem"
	_trem_node.add_child(_trem_visual)

	# Sombra no trilho
	var sombra := Polygon2D.new()
	sombra.color = Color(0.05, 0.04, 0.03, 0.45)
	sombra.polygon = PackedVector2Array([
		Vector2(-180, 14), Vector2(175, 14), Vector2(185, 34), Vector2(-185, 34)
	])
	_trem_visual.add_child(sombra)

	# Vagão de carga (traseiro)
	var vagao := Polygon2D.new()
	vagao.color = Color(0.32, 0.21, 0.14, 1.0)
	vagao.polygon = PackedVector2Array([
		Vector2(-175, -34), Vector2(-22, -34), Vector2(-22, 22), Vector2(-175, 22)
	])
	_trem_visual.add_child(vagao)

	var teto_vagao := Polygon2D.new()
	teto_vagao.color = Color(0.22, 0.14, 0.1, 1.0)
	teto_vagao.polygon = PackedVector2Array([
		Vector2(-179, -40), Vector2(-18, -40), Vector2(-18, -28), Vector2(-179, -28)
	])
	_trem_visual.add_child(teto_vagao)

	# Engate metálico
	var engate := Polygon2D.new()
	engate.color = Color(0.14, 0.14, 0.16, 1.0)
	engate.polygon = PackedVector2Array([
		Vector2(-24, -6), Vector2(-2, -6), Vector2(-2, 6), Vector2(-24, 6)
	])
	_trem_visual.add_child(engate)

	# Corpo da Locomotiva a Vapor (dianteiro)
	var loco := Polygon2D.new()
	loco.color = Color(0.16, 0.16, 0.19, 1.0)
	loco.polygon = PackedVector2Array([
		Vector2(-4, -36), Vector2(158, -36), Vector2(174, -14), Vector2(174, 22), Vector2(-4, 22)
	])
	_trem_visual.add_child(loco)

	# Faixa dourada/vermelha lateral
	var faixa := Polygon2D.new()
	faixa.color = Color(0.84, 0.26, 0.18, 1.0)
	faixa.polygon = PackedVector2Array([
		Vector2(-2, -10), Vector2(168, -10), Vector2(168, -2), Vector2(-2, -2)
	])
	_trem_visual.add_child(faixa)

	# Cabine do maquinista
	var cabine := Polygon2D.new()
	cabine.color = Color(0.24, 0.22, 0.25, 1.0)
	cabine.polygon = PackedVector2Array([
		Vector2(-2, -52), Vector2(56, -52), Vector2(56, -30), Vector2(-2, -30)
	])
	_trem_visual.add_child(cabine)

	var janela := Polygon2D.new()
	janela.color = Color(1.0, 0.84, 0.42, 0.95)
	janela.polygon = PackedVector2Array([
		Vector2(10, -46), Vector2(44, -46), Vector2(44, -34), Vector2(10, -34)
	])
	_trem_visual.add_child(janela)

	# Chaminé + fumaça
	var chamine := Polygon2D.new()
	chamine.color = Color(0.1, 0.1, 0.12, 1.0)
	chamine.polygon = PackedVector2Array([
		Vector2(118, -54), Vector2(138, -54), Vector2(134, -34), Vector2(122, -34)
	])
	_trem_visual.add_child(chamine)

	_trem_fumaca = CPUParticles2D.new()
	_trem_fumaca.position = Vector2(128, -56)
	_trem_fumaca.amount = 24
	_trem_fumaca.lifetime = 0.9
	_trem_fumaca.direction = Vector2(-1, -0.6)
	_trem_fumaca.spread = 28.0
	_trem_fumaca.gravity = Vector2(0, -25)
	_trem_fumaca.initial_velocity_min = 40.0
	_trem_fumaca.initial_velocity_max = 90.0
	_trem_fumaca.scale_amount_min = 6.0
	_trem_fumaca.scale_amount_max = 13.0
	_trem_fumaca.color = Color(0.75, 0.72, 0.7, 0.55)
	_trem_fumaca.emitting = false
	_trem_visual.add_child(_trem_fumaca)

	# Farol dianteiro potente
	var farol_cone := Polygon2D.new()
	farol_cone.color = Color(1.0, 0.92, 0.55, 0.32)
	farol_cone.polygon = PackedVector2Array([
		Vector2(174, -8), Vector2(410, -56), Vector2(410, 44), Vector2(174, 8)
	])
	_trem_visual.add_child(farol_cone)

	var farol_luz := PointLight2D.new()
	farol_luz.position = Vector2(260, -4)
	farol_luz.color = Color(1.0, 0.9, 0.55, 1.0)
	farol_luz.energy = 1.3
	farol_luz.texture = _criar_textura_luz_radial(128)
	farol_luz.texture_scale = 2.8
	_trem_visual.add_child(farol_luz)

	var col := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(342, 54)
	col.shape = rect
	col.position = Vector2(0, -4)
	_trem_node.add_child(col)

	_trem_node.body_entered.connect(_on_trem_atingiu)
	pai_trem.add_child(_trem_node)


func _atualizar_trem(delta: float) -> void:
	match _estado_trem:
		"espera":
			_timer_trem -= delta
			if _timer_trem <= 0.0:
				_estado_trem = "aviso"
				_timer_trem = TRILHOS_TEMPO_AVISO
				if is_instance_valid(_aviso_trem_visual):
					_aviso_trem_visual.visible = true
				_tocar_sfx_perigo(0.68)
				if is_instance_valid(player) and player.global_position.y > 960.0:
					mostrar_aviso("ALERTA! Trem se aproximando nos trilhos! Afaste-se da linha férrea!", 2.5)
		"aviso":
			_timer_trem -= delta
			if is_instance_valid(_aviso_trem_visual):
				var pulso: float = 0.5 + 0.5 * sin(_tempo_fase * 16.0)
				_aviso_trem_visual.color = Color(1.0, 0.22, 0.14, 0.14 + pulso * 0.34)
			if _timer_trem <= 0.0:
				_estado_trem = "passando"
				if is_instance_valid(_aviso_trem_visual):
					_aviso_trem_visual.visible = false
				if is_instance_valid(_trem_node):
					if is_instance_valid(_trem_visual):
						_trem_visual.scale.x = float(_direcao_trem)
					_trem_node.position = Vector2(-360.0 if _direcao_trem == 1 else 2560.0, TRILHOS_Y_CENTRO)
					_trem_node.visible = true
					_trem_node.monitoring = true
				if is_instance_valid(_trem_fumaca):
					_trem_fumaca.emitting = true
				_tocar_sfx_perigo(0.58)
		"passando":
			if is_instance_valid(_trem_node):
				_trem_node.position.x += float(_direcao_trem) * TREM_VELOCIDADE * delta
				if is_instance_valid(player) and absf(player.global_position.y - TRILHOS_Y_CENTRO) < 220.0:
					if absf(player.global_position.x - _trem_node.position.x) < 420.0:
						player.aplicar_tremor_camera(2.8, 0.14)
				var saiu: bool = (_direcao_trem == 1 and _trem_node.position.x > 2620.0) or (_direcao_trem == -1 and _trem_node.position.x < -420.0)
				if saiu:
					_trem_node.visible = false
					_trem_node.monitoring = false
					if is_instance_valid(_trem_fumaca):
						_trem_fumaca.emitting = false
					_direcao_trem = -_direcao_trem
					_estado_trem = "espera"
					_timer_trem = TRILHOS_INTERVALO


func _on_trem_atingiu(body: Node2D) -> void:
	if _esta_pausado_fase3():
		return
	if body == player or body.is_in_group("player"):
		_acionar_derrota_trem()


func _acionar_derrota_trem() -> void:
	if _derrota_ativa or _em_transicao:
		return
	if is_instance_valid(player):
		player.aplicar_tremor_camera(10.0, 0.4)
	_tocar_sfx_perigo(0.55)
	_acionar_derrota(
		"ATINGIDO PELO TREM!",
		"O trem de carga cruzou os trilhos em alta velocidade! Saia da linha férrea assim que o alerta vermelho piscar."
	)


# ==============================================================================
# 6. OVERRIDES DE DETECÇÃO E OBJETIVOS (INTEGRAÇÃO COM VIDAS E SEDE)
# ==============================================================================

func _on_jogador_detectado(_patrulha: PatrulhaTopDown) -> void:
	if _esta_pausado_fase3() or _esta_invencivel():
		return
	_sofrer_captura_stealth(
		mensagem_alerta_stealth,
		"CAPTURADO PELOS GUARDAS!",
		"Os guardas do Campo do Patu te cercaram! Observe o trajeto das lanternas e avance nos momentos seguros."
	)


func _sofrer_captura_stealth(msg_aviso: String, titulo_derrota: String, motivo_derrota: String) -> void:
	_invencivel_ate = _tempo_fase + DURACAO_INVENCIVEL + 0.5
	_vidas_atuais -= 1
	_tocar_sfx_perigo(1.0)
	_atualizar_hud_sobrevivencia()

	if _vidas_atuais <= 0:
		if is_instance_valid(player):
			player.aplicar_tremor_camera(8.0, 0.35)
		_acionar_derrota(titulo_derrota, motivo_derrota)
		return

	if is_instance_valid(player):
		player.aplicar_tremor_camera(6.5, 0.3)
		player.bloqueado = true
		var tw: Tween = create_tween()
		tw.tween_property(player, "modulate", Color(1.0, 0.38, 0.38, 1.0), 0.16)
		tw.tween_property(player, "modulate", Color.WHITE, 0.22)
		tw.tween_callback(func() -> void:
			if not _derrota_ativa and is_instance_valid(player):
				player.global_position = ponto_seguro_stealth
				player.bloqueado = false
		)
	mostrar_aviso("%s (Vidas: %d/%d)" % [msg_aviso, _vidas_atuais, MAX_VIDAS], 3.8)


func _on_interativo_acionado(item: InterativoTopDown) -> void:
	super._on_interativo_acionado(item)
	if not is_instance_valid(item):
		return
	if item.id_interativo == "agua_limpa":
		_tem_cantil = true
		_hidratacao = 100.0
		_aviso_sede_enviado = false
		_atualizar_hud_sobrevivencia()
		mostrar_aviso("Cantil de Água Limpa! Hidratação 100% e a sede agora diminui mais devagar!", 4.0)
	elif item.id_interativo == "caixa_remedios":
		if _vidas_atuais < MAX_VIDAS:
			_vidas_atuais = mini(MAX_VIDAS, _vidas_atuais + 1)
			_atualizar_hud_sobrevivencia()
			mostrar_aviso("Os remédios restauraram +1 vida! (%d/%d vidas)" % [_vidas_atuais, MAX_VIDAS], 3.6)
	elif item.id_interativo == "comida_mantimentos":
		mostrar_aviso("Mantimentos coletados! Levando comida para os retirantes do campo.", 3.6)
	elif item.id_interativo == "npc_retirante":
		if _objetivos_concluidos >= total_objetivos and not _recursos_entregues:
			_recursos_entregues = true
			if is_instance_valid(portal_retorno):
				portal_retorno.desbloquear_portal()
			if is_instance_valid(_sfx_fase) and SOM_VITORIA != null:
				_sfx_fase.stream = SOM_VITORIA
				_sfx_fase.play()
			_atualizar_hud()
			mostrar_aviso("★ Recursos entregues! Siga pelos trilhos do trem ao sul (leste) para sair [ E ]!", 6.0)


func _verificar_conclusao_objetivos() -> void:
	if _objetivos_concluidos >= total_objetivos and not _recursos_entregues:
		if is_instance_valid(_sfx_fase) and SOM_VITORIA != null:
			_sfx_fase.stream = SOM_VITORIA
			_sfx_fase.play()
		_atualizar_hud()
		mostrar_aviso("★ Você reuniu Água, Remédios e Comida! Volte pela brecha da cerca e entregue aos retirantes [ E ]!", 5.5)


func _atualizar_hud() -> void:
	super._atualizar_hud()
	if not is_instance_valid(label_objetivo):
		return
	if _objetivos_concluidos >= total_objetivos:
		if _recursos_entregues:
			label_objetivo.text = "Saída revelada! Siga pelos trilhos do trem ao sul [ E ]"
		else:
			label_objetivo.text = "Volte ao campo e entregue os recursos aos retirantes [ E ] (%d/%d)" % [_objetivos_concluidos, total_objetivos]


func _checar_colisoes_continuas() -> void:
	if not is_instance_valid(player) or _derrota_ativa or _em_transicao:
		return

	# Verifica se o trem passou por cima do jogador parado nos trilhos
	if _estado_trem == "passando" and is_instance_valid(_trem_node) and _trem_node.monitoring:
		if _trem_node.overlaps_body(player):
			_acionar_derrota_trem()
			return

	if _esta_invencivel():
		return

	# Verifica holofotes caso a invencibilidade acabe dentro do feixe
	for h: Dictionary in _holofotes:
		var area_h: Area2D = h["area"] as Area2D
		if is_instance_valid(area_h) and area_h.overlaps_body(player):
			_acionar_dano_holofote(h["cone"] as Polygon2D)
			return

	# Verifica arame farpado contínuo
	for area_a: Area2D in _areas_arame:
		if is_instance_valid(area_a) and area_a.overlaps_body(player):
			_aplicar_dano_arame(area_a.global_position)
			return


func _esta_invencivel() -> bool:
	return _tempo_fase < _invencivel_ate


func _atualizar_invencibilidade_visual() -> void:
	if not is_instance_valid(player):
		return
	if _esta_invencivel():
		player.modulate.a = 0.45 if int(_tempo_fase * 14.0) % 2 == 0 else 1.0
	elif player.modulate.a < 0.99:
		player.modulate.a = 1.0


# ==============================================================================
# 7. HUD DE SOBREVIVÊNCIA E TELA DE DERROTA (GAME OVER)
# ==============================================================================

func _criar_hud_sobrevivencia_e_derrota() -> void:
	_layer_desafio = CanvasLayer.new()
	_layer_desafio.name = "CanvasLayerDesafioPatu"
	_layer_desafio.layer = 20
	add_child(_layer_desafio)

	# Vinheta de calor crítico (sede baixa)
	_vinheta_calor = ColorRect.new()
	_vinheta_calor.set_anchors_preset(Control.PRESET_FULL_RECT)
	_vinheta_calor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vinheta_calor.color = Color(0.85, 0.22, 0.08, 0.0)
	_vinheta_calor.visible = false
	_layer_desafio.add_child(_vinheta_calor)

	# Painel de Sobrevivência (canto superior direito, abaixo do botão Opções, sem sobrepor avisos)
	var painel := PanelContainer.new()
	painel.anchor_left = 1.0
	painel.anchor_right = 1.0
	painel.offset_left = -248.0
	painel.offset_top = 62.0
	painel.offset_right = -18.0
	painel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	painel.add_theme_stylebox_override("panel", _criar_stylebox(Color(0.11, 0.08, 0.05, 0.9), Color(0.92, 0.76, 0.42, 1.0), 2))
	_layer_desafio.add_child(painel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 5)
	painel.add_child(vbox)

	var linha_vidas := HBoxContainer.new()
	linha_vidas.add_theme_constant_override("separation", 6)
	vbox.add_child(linha_vidas)

	_label_vidas = Label.new()
	_label_vidas.add_theme_font_override("font", FONTE_HUD)
	_label_vidas.add_theme_font_size_override("font_size", 13)
	_label_vidas.add_theme_color_override("font_color", Color(1.0, 0.48, 0.44, 1.0))
	linha_vidas.add_child(_label_vidas)

	_style_pip_ativo = _criar_pip_style(Color(0.96, 0.26, 0.22, 1.0))
	_style_pip_vazio = _criar_pip_style(Color(0.24, 0.18, 0.16, 0.75))
	_pips_vida.clear()
	for i: int in range(MAX_VIDAS):
		var pip := Panel.new()
		pip.custom_minimum_size = Vector2(14, 14)
		pip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		pip.add_theme_stylebox_override("panel", _style_pip_ativo)
		linha_vidas.add_child(pip)
		_pips_vida.append(pip)

	_label_sede = Label.new()
	_label_sede.add_theme_font_override("font", FONTE_HUD)
	_label_sede.add_theme_font_size_override("font_size", 11)
	_label_sede.add_theme_color_override("font_color", Color(0.66, 0.9, 1.0, 1.0))
	vbox.add_child(_label_sede)

	_barra_sede = ProgressBar.new()
	_barra_sede.min_value = 0.0
	_barra_sede.max_value = 100.0
	_barra_sede.value = 100.0
	_barra_sede.show_percentage = false
	_barra_sede.custom_minimum_size = Vector2(200, 11)
	var bg_barra := StyleBoxFlat.new()
	bg_barra.bg_color = Color(0.18, 0.14, 0.11, 1.0)
	bg_barra.corner_radius_top_left = 4
	bg_barra.corner_radius_top_right = 4
	bg_barra.corner_radius_bottom_right = 4
	bg_barra.corner_radius_bottom_left = 4
	var fill_barra := StyleBoxFlat.new()
	fill_barra.bg_color = Color(0.32, 0.78, 0.96, 1.0)
	fill_barra.corner_radius_top_left = 4
	fill_barra.corner_radius_top_right = 4
	fill_barra.corner_radius_bottom_right = 4
	fill_barra.corner_radius_bottom_left = 4
	_barra_sede.add_theme_stylebox_override("background", bg_barra)
	_barra_sede.add_theme_stylebox_override("fill", fill_barra)
	vbox.add_child(_barra_sede)

	_label_trilhos = Label.new()
	_label_trilhos.add_theme_font_override("font", FONTE_HUD)
	_label_trilhos.add_theme_font_size_override("font_size", 11)
	_label_trilhos.add_theme_color_override("font_color", Color(0.86, 0.82, 0.72, 1.0))
	vbox.add_child(_label_trilhos)

	# Overlay de Derrota (Game Over)
	_painel_derrota = ColorRect.new()
	_painel_derrota.name = "OverlayDerrotaPatu"
	_painel_derrota.set_anchors_preset(Control.PRESET_FULL_RECT)
	_painel_derrota.color = Color(0.05, 0.02, 0.02, 0.84)
	_painel_derrota.visible = false
	_layer_desafio.add_child(_painel_derrota)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_painel_derrota.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(540, 270)
	card.add_theme_stylebox_override("panel", _criar_stylebox(Color(0.12, 0.06, 0.05, 0.97), Color(0.95, 0.36, 0.28, 1.0), 3))
	center.add_child(card)

	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 16)
	card.add_child(box)

	_label_titulo_derrota = Label.new()
	_label_titulo_derrota.text = "VOCÊ PERDEU!"
	_label_titulo_derrota.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label_titulo_derrota.add_theme_font_override("font", FONTE_HUD)
	_label_titulo_derrota.add_theme_font_size_override("font_size", 26)
	_label_titulo_derrota.add_theme_color_override("font_color", Color(1.0, 0.42, 0.34, 1.0))
	box.add_child(_label_titulo_derrota)

	_label_motivo_derrota = Label.new()
	_label_motivo_derrota.text = "Tente novamente com mais cuidado."
	_label_motivo_derrota.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label_motivo_derrota.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label_motivo_derrota.add_theme_font_override("font", FONTE_HUD)
	_label_motivo_derrota.add_theme_font_size_override("font_size", 15)
	_label_motivo_derrota.add_theme_color_override("font_color", Color(0.96, 0.92, 0.85, 1.0))
	box.add_child(_label_motivo_derrota)

	var botoes := HBoxContainer.new()
	botoes.alignment = BoxContainer.ALIGNMENT_CENTER
	botoes.add_theme_constant_override("separation", 18)
	box.add_child(botoes)

	var btn_tentar := Button.new()
	btn_tentar.text = "Tentar Novamente [ R ]"
	btn_tentar.custom_minimum_size = Vector2(220, 44)
	btn_tentar.add_theme_font_override("font", FONTE_HUD)
	btn_tentar.add_theme_font_size_override("font_size", 14)
	btn_tentar.add_theme_color_override("font_color", Color(1.0, 0.95, 0.82, 1.0))
	btn_tentar.add_theme_stylebox_override("normal", _criar_stylebox(Color(0.55, 0.16, 0.12, 1.0), Color(1.0, 0.78, 0.42, 1.0), 2))
	btn_tentar.add_theme_stylebox_override("hover", _criar_stylebox(Color(0.72, 0.22, 0.16, 1.0), Color(1.0, 0.9, 0.58, 1.0), 2))
	btn_tentar.pressed.connect(_reiniciar_fase)
	botoes.add_child(btn_tentar)

	var btn_museu := Button.new()
	btn_museu.text = "Voltar ao Museu"
	btn_museu.custom_minimum_size = Vector2(180, 44)
	btn_museu.add_theme_font_override("font", FONTE_HUD)
	btn_museu.add_theme_font_size_override("font_size", 14)
	btn_museu.add_theme_color_override("font_color", Color(0.95, 0.9, 0.78, 1.0))
	btn_museu.add_theme_stylebox_override("normal", _criar_stylebox(Color(0.18, 0.14, 0.1, 1.0), Color(0.85, 0.7, 0.42, 1.0), 2))
	btn_museu.add_theme_stylebox_override("hover", _criar_stylebox(Color(0.28, 0.22, 0.15, 1.0), Color(1.0, 0.86, 0.52, 1.0), 2))
	btn_museu.pressed.connect(_voltar_ao_museu_apos_derrota)
	botoes.add_child(btn_museu)


func _atualizar_hud_sobrevivencia() -> void:
	if is_instance_valid(_label_vidas):
		_label_vidas.text = "Vidas (%d/%d):" % [_vidas_atuais, MAX_VIDAS]
		if _vidas_atuais <= 1:
			var pisca: bool = int(_tempo_fase * 6.0) % 2 == 0
			_label_vidas.add_theme_color_override("font_color", Color(1.0, 0.22, 0.18, 1.0) if pisca else Color(1.0, 0.72, 0.55, 1.0))
		else:
			_label_vidas.add_theme_color_override("font_color", Color(1.0, 0.48, 0.44, 1.0))

	if _ultimas_vidas_hud != _vidas_atuais:
		_ultimas_vidas_hud = _vidas_atuais
		for i: int in range(_pips_vida.size()):
			var pip: Panel = _pips_vida[i]
			if is_instance_valid(pip):
				pip.add_theme_stylebox_override("panel", _style_pip_ativo if i < _vidas_atuais else _style_pip_vazio)

	if is_instance_valid(_label_sede):
		var sufixo: String = " • Sombra!" if _na_sombra else (" • Cantil" if _tem_cantil else " • Seca")
		_label_sede.text = "Água: %d%%%s" % [int(round(_hidratacao)), sufixo]
		if _na_sombra:
			_label_sede.add_theme_color_override("font_color", Color(0.55, 1.0, 0.76, 1.0))
		elif _hidratacao < 30.0:
			_label_sede.add_theme_color_override("font_color", Color(1.0, 0.42, 0.32, 1.0))
		elif _hidratacao < 55.0:
			_label_sede.add_theme_color_override("font_color", Color(1.0, 0.84, 0.42, 1.0))
		else:
			_label_sede.add_theme_color_override("font_color", Color(0.66, 0.9, 1.0, 1.0))

	if is_instance_valid(_barra_sede):
		_barra_sede.value = _hidratacao
		var fill_sb: StyleBoxFlat = _barra_sede.get_theme_stylebox("fill") as StyleBoxFlat
		if fill_sb != null:
			if _na_sombra:
				fill_sb.bg_color = Color(0.35, 0.9, 0.65, 1.0)
			elif _hidratacao < 30.0:
				fill_sb.bg_color = Color(0.95, 0.26, 0.2, 1.0)
			elif _hidratacao < 55.0:
				fill_sb.bg_color = Color(0.95, 0.74, 0.26, 1.0)
			else:
				fill_sb.bg_color = Color(0.32, 0.78, 0.96, 1.0)

	if is_instance_valid(_label_trilhos):
		match _estado_trem:
			"aviso":
				_label_trilhos.text = "TRILHOS: TREM VINDO! SAIA!"
				_label_trilhos.add_theme_color_override("font_color", Color(1.0, 0.38, 0.28, 1.0))
			"passando":
				_label_trilhos.text = "TRILHOS: TREM PASSANDO!"
				_label_trilhos.add_theme_color_override("font_color", Color(1.0, 0.78, 0.34, 1.0))
			_:
				_label_trilhos.text = "Trilhos: Livres (trem em %ds)" % maxi(1, int(ceil(_timer_trem)))
				_label_trilhos.add_theme_color_override("font_color", Color(0.84, 0.8, 0.7, 1.0))


func _acionar_derrota(titulo: String, motivo: String) -> void:
	if _derrota_ativa or _em_transicao:
		return
	_derrota_ativa = true
	if is_instance_valid(player):
		player.bloqueado = true
		player.modulate = Color(1.0, 0.4, 0.4, 1.0)
	if is_instance_valid(_label_titulo_derrota):
		_label_titulo_derrota.text = titulo
	if is_instance_valid(_label_motivo_derrota):
		_label_motivo_derrota.text = motivo
	if is_instance_valid(_painel_derrota):
		_painel_derrota.visible = true
		_painel_derrota.modulate.a = 0.0
		var tw: Tween = create_tween()
		tw.tween_property(_painel_derrota, "modulate:a", 1.0, 0.32)


func _reiniciar_fase() -> void:
	if _em_transicao:
		return
	_em_transicao = true
	get_tree().reload_current_scene()


func _voltar_ao_museu_apos_derrota() -> void:
	if _em_transicao:
		return
	_em_transicao = true
	get_tree().change_scene_to_file(CENA_MUSEU)


# ==============================================================================
# UTILITÁRIOS
# ==============================================================================

func _tocar_sfx_perigo(pitch: float = 1.0) -> void:
	if is_instance_valid(_sfx_perigo) and SOM_ALERTA_PATU != null:
		_sfx_perigo.stream = SOM_ALERTA_PATU
		_sfx_perigo.pitch_scale = pitch
		_sfx_perigo.play()


func _criar_pip_style(cor: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = cor
	sb.border_width_left = 1
	sb.border_width_top = 1
	sb.border_width_right = 1
	sb.border_width_bottom = 1
	sb.border_color = Color(1.0, 0.88, 0.58, 0.9)
	sb.corner_radius_top_left = 3
	sb.corner_radius_top_right = 3
	sb.corner_radius_bottom_right = 3
	sb.corner_radius_bottom_left = 3
	return sb


func _criar_stylebox(bg: Color, borda: Color, largura_borda: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.content_margin_left = 14.0
	sb.content_margin_top = 10.0
	sb.content_margin_right = 14.0
	sb.content_margin_bottom = 10.0
	sb.bg_color = bg
	sb.border_width_left = largura_borda
	sb.border_width_top = largura_borda
	sb.border_width_right = largura_borda
	sb.border_width_bottom = largura_borda
	sb.border_color = borda
	sb.corner_radius_top_left = 8
	sb.corner_radius_top_right = 8
	sb.corner_radius_bottom_right = 8
	sb.corner_radius_bottom_left = 8
	return sb


func _criar_textura_luz_radial(tamanho: int) -> GradientTexture2D:
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	grad.colors = PackedColorArray([
		Color(1.0, 0.92, 0.58, 0.9),
		Color(1.0, 0.82, 0.42, 0.35),
		Color(1.0, 0.72, 0.3, 0.0)
	])
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.width = tamanho
	tex.height = tamanho
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	return tex
