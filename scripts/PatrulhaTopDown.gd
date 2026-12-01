extends CharacterBody2D
class_name PatrulhaTopDown
## Patrulheiro top-down para mecânicas de furtividade (Polícia Volante na Fase 2 e Guardas na Fase 3).
## Percorre waypoints com cone de visão visível e emite sinal caso aviste o jogador.

signal jogador_detectado(patrulha: PatrulhaTopDown)

@export var textura_guarda: Texture2D
@export var velocidade: float = 95.0
@export var tempo_pausa_ponto: float = 1.4
@export var pontos_patrulha: PackedVector2Array = PackedVector2Array([Vector2.ZERO, Vector2(260, 0)])
@export var cor_cone_visao: Color = Color(1.0, 0.78, 0.25, 0.26)
@export var cor_cone_alerta: Color = Color(1.0, 0.22, 0.18, 0.45)

var _origem_global: Vector2 = Vector2.ZERO
var _indice_alvo: int = 1
var _timer_pausa: float = 0.0
var _cooldown_alerta: float = 0.0
var _sfx_alerta: AudioStreamPlayer2D

const SOM_ALERTA: AudioStream = preload("res://audios/npcs/npc_alerta.ogg")

@onready var sprite: Sprite2D = get_node_or_null("Sprite2D") as Sprite2D
@onready var cone_pivot: Node2D = get_node_or_null("ConeVisaoPivot") as Node2D
@onready var area_visao: Area2D = get_node_or_null("ConeVisaoPivot/AreaVisao") as Area2D
@onready var poligono_visao: Polygon2D = get_node_or_null("ConeVisaoPivot/PoligonoVisao") as Polygon2D


func _ready() -> void:
	add_to_group("patrulha_topdown")
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	_origem_global = global_position

	_sfx_alerta = AudioStreamPlayer2D.new()
	_sfx_alerta.bus = &"efeitos"
	_sfx_alerta.stream = SOM_ALERTA
	add_child(_sfx_alerta)

	if is_instance_valid(sprite) and textura_guarda != null:
		sprite.texture = textura_guarda

	if is_instance_valid(poligono_visao):
		poligono_visao.color = cor_cone_visao

	if is_instance_valid(area_visao):
		area_visao.body_entered.connect(_on_visao_entered)


func _physics_process(delta: float) -> void:
	if _cooldown_alerta > 0.0:
		_cooldown_alerta -= delta

	if pontos_patrulha.size() < 2:
		return

	if _timer_pausa > 0.0:
		_timer_pausa -= delta
		velocity = Vector2.ZERO
		return

	var destino: Vector2 = _origem_global + pontos_patrulha[_indice_alvo]
	var dif: Vector2 = destino - global_position
	if dif.length() < 8.0:
		_timer_pausa = tempo_pausa_ponto
		_indice_alvo = (_indice_alvo + 1) % pontos_patrulha.size()
		velocity = Vector2.ZERO
		return

	var dir: Vector2 = dif.normalized()
	velocity = dir * velocidade
	move_and_slide()

	if is_instance_valid(sprite) and absf(dir.x) > 0.15:
		sprite.flip_h = dir.x < 0.0

	if is_instance_valid(cone_pivot):
		cone_pivot.rotation = lerp_angle(cone_pivot.rotation, dir.angle(), delta * 7.0)


func _on_visao_entered(body: Node2D) -> void:
	if _cooldown_alerta > 0.0:
		return
	if body.is_in_group("player"):
		_cooldown_alerta = 2.0
		if is_instance_valid(_sfx_alerta):
			_sfx_alerta.play()
		if is_instance_valid(poligono_visao):
			poligono_visao.color = cor_cone_alerta
			var tw: Tween = create_tween()
			tw.tween_property(poligono_visao, "color", cor_cone_visao, 1.0)
		jogador_detectado.emit(self)
