extends CharacterBody2D
class_name PlayerTopDown
## Controlador Top-Down 4 direções (estilo Stardew Valley) usando o AvatarVisual customizado 4x3.
## Sem gravidade (MOTION_MODE_FLOATING), compatível com y_sort_enabled e customizações do Global.

signal interagiu_cenario(posicao_global: Vector2)

@export var velocidade: float = 280.0
@export var aceleracao: float = 1900.0
@export var atrito: float = 2200.0
@export var limite_camera_esquerda: int = 0
@export var limite_camera_topo: int = 0
@export var limite_camera_direita: int = 2200
@export var limite_camera_baixo: int = 1400

const INTERVALO_PASSO: float = 0.28
const SONS_PASSOS: Array[AudioStream] = [
	preload("res://audios/personagem/passo_1.ogg"),
	preload("res://audios/personagem/passo_2.ogg"),
	preload("res://audios/personagem/passo_3.ogg"),
]
const SOM_INTERAGIR: AudioStream = preload("res://audios/personagem/interagir.ogg")

var bloqueado: bool = false
var ultima_direcao: Vector2 = Vector2.DOWN
var _estava_andando: bool = false
var _timer_passo: float = 0.0
var _tween_escala: Tween
var _tween_camera: Tween
var _sfx: AudioStreamPlayer2D

@onready var avatar_visual: Node2D = get_node_or_null("AvatarVisual") as Node2D
@onready var camera: Camera2D = get_node_or_null("Camera2D") as Camera2D
@onready var poeira_passos: CPUParticles2D = get_node_or_null("PoeiraPassos") as CPUParticles2D


func _ready() -> void:
	add_to_group("player")
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING

	_sfx = AudioStreamPlayer2D.new()
	_sfx.bus = &"efeitos"
	add_child(_sfx)

	if is_instance_valid(avatar_visual) and avatar_visual.has_method("carregar_do_global"):
		avatar_visual.carregar_do_global()
		avatar_visual.tocar_animacao("idle_front")

	configurar_limites_camera(limite_camera_esquerda, limite_camera_topo, limite_camera_direita, limite_camera_baixo)


func configurar_limites_camera(esq: int, topo: int, dir: int, baixo: int) -> void:
	limite_camera_esquerda = esq
	limite_camera_topo = topo
	limite_camera_direita = dir
	limite_camera_baixo = baixo
	if is_instance_valid(camera):
		camera.limit_left = esq
		camera.limit_top = topo
		camera.limit_right = dir
		camera.limit_bottom = baixo


func _physics_process(delta: float) -> void:
	if bloqueado:
		velocity = velocity.move_toward(Vector2.ZERO, atrito * delta)
		move_and_slide()
		_atualizar_animacao(delta)
		return

	var dir: Vector2 = Input.get_vector("left", "right", "up", "down")
	if dir != Vector2.ZERO:
		velocity = velocity.move_toward(dir * velocidade, aceleracao * delta)
		ultima_direcao = dir
		if not _estava_andando:
			_estava_andando = true
			_animar_squash(Vector2(0.152, 0.168), 0.12)
	else:
		velocity = velocity.move_toward(Vector2.ZERO, atrito * delta)
		if _estava_andando and velocity.length() < 15.0:
			_estava_andando = false
			_animar_squash(Vector2(0.168, 0.152), 0.12)

	move_and_slide()
	_atualizar_animacao(delta)


func _atualizar_animacao(delta: float) -> void:
	var andando: bool = velocity.length() > 18.0
	if is_instance_valid(poeira_passos):
		poeira_passos.emitting = andando

	if andando:
		_tocar_direcao("walk", ultima_direcao)
		_timer_passo -= delta
		if _timer_passo <= 0.0:
			_timer_passo = INTERVALO_PASSO
			var idx: int = randi() % SONS_PASSOS.size()
			_tocar_sfx(SONS_PASSOS[idx], 0.92, 1.08)
	else:
		_tocar_direcao("idle", ultima_direcao)
		_timer_passo = 0.05


func _tocar_direcao(prefixo: String, dir: Vector2) -> void:
	if not is_instance_valid(avatar_visual):
		return
	if absf(dir.x) >= absf(dir.y):
		if avatar_visual.has_method("definir_espelhamento"):
			avatar_visual.definir_espelhamento(dir.x < 0.0)
		if avatar_visual.has_method("tocar_animacao"):
			avatar_visual.tocar_animacao(prefixo + "_side")
	else:
		if avatar_visual.has_method("definir_espelhamento"):
			avatar_visual.definir_espelhamento(false)
		if avatar_visual.has_method("tocar_animacao"):
			if dir.y < 0.0:
				avatar_visual.tocar_animacao(prefixo + "_back")
			else:
				avatar_visual.tocar_animacao(prefixo + "_front")


func feedback_interacao() -> void:
	_tocar_sfx(SOM_INTERAGIR, 0.96, 1.06)
	aplicar_tremor_camera(3.2, 0.18)
	_animar_squash(Vector2(0.175, 0.145), 0.16)
	interagiu_cenario.emit(global_position)


func aplicar_tremor_camera(intensidade: float = 3.5, duracao: float = 0.2) -> void:
	if not is_instance_valid(camera):
		return
	if is_instance_valid(_tween_camera):
		_tween_camera.kill()
	_tween_camera = create_tween()
	var passos: int = 5
	var dt: float = duracao / float(passos)
	for i: int in range(passos - 1):
		var fator: float = 1.0 - (float(i) / float(passos))
		var desloc := Vector2(
			randf_range(-intensidade, intensidade) * fator,
			randf_range(-intensidade, intensidade) * fator
		)
		_tween_camera.tween_property(camera, "offset", desloc, dt).set_trans(Tween.TRANS_SINE)
	_tween_camera.tween_property(camera, "offset", Vector2.ZERO, dt).set_trans(Tween.TRANS_SINE)


func _animar_squash(escala_pico: Vector2, duracao: float) -> void:
	if not is_instance_valid(avatar_visual):
		return
	if is_instance_valid(_tween_escala):
		_tween_escala.kill()
	_tween_escala = create_tween()
	_tween_escala.tween_property(avatar_visual, "scale", escala_pico, duracao * 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween_escala.tween_property(avatar_visual, "scale", Vector2(0.16, 0.16), duracao * 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _tocar_sfx(stream: AudioStream, pitch_min: float = 0.95, pitch_max: float = 1.05) -> void:
	if is_instance_valid(_sfx) and stream != null:
		_sfx.stream = stream
		_sfx.pitch_scale = randf_range(pitch_min, pitch_max)
		_sfx.play()
