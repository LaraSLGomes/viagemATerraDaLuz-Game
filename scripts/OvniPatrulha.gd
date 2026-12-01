extends Node2D
class_name OvniPatrulha
## OVNI patrulheiro do céu noturno de Quixadá.
## Sobrevoa acima do jogador, alternando entre busca, alerta (amarelo) e feixe de abdução (ciano intenso).

signal jogador_capturado(ovni: OvniPatrulha)

enum EstadoFeixe { BUSCANDO, ALERTA, ABDUZINDO }

@export var limite_min_x: float = 520.0
@export var limite_max_x: float = 1350.0
@export var velocidade_patrulha: float = 165.0
@export var atraso_inicial_ciclo: float = 0.0
@export var duracao_busca: float = 2.0
@export var duracao_alerta: float = 0.85
@export var duracao_feixe: float = 1.45

var _direcao: float = 1.0
var _estado: EstadoFeixe = EstadoFeixe.BUSCANDO
var _timer_estado: float = 0.0
var _tempo_voo: float = 0.0
var _y_base: float = 185.0
var _jogador_no_feixe: bool = false

@onready var sprite_ovni: Sprite2D = get_node_or_null("SpriteOvni") as Sprite2D
@onready var feixe_visual: Polygon2D = get_node_or_null("FeixeVisual") as Polygon2D
@onready var area_feixe: Area2D = get_node_or_null("AreaFeixe") as Area2D
@onready var luz_ovni: PointLight2D = get_node_or_null("LuzOvni") as PointLight2D


func _ready() -> void:
	_y_base = position.y
	_timer_estado = duracao_busca + atraso_inicial_ciclo
	if is_instance_valid(area_feixe):
		area_feixe.body_entered.connect(_on_feixe_entered)
		area_feixe.body_exited.connect(_on_feixe_exited)
	_aplicar_visual_estado()


func _process(delta: float) -> void:
	_tempo_voo += delta

	# Movimento horizontal do OVNI (persegue suavemente o jogador se ele estiver na faixa)
	var fase: Node = get_tree().current_scene
	var player_ref: Node2D = fase.get("player") as Node2D if is_instance_valid(fase) else null
	var pausado: bool = false
	if is_instance_valid(fase) and fase.has_method("esta_pausada"):
		pausado = bool(fase.call("esta_pausada"))
	if pausado:
		return

	var vel_atual: float = velocidade_patrulha
	if _estado == EstadoFeixe.ALERTA:
		vel_atual *= 0.45 # desacelera mirando antes de ligar o feixe
	elif _estado == EstadoFeixe.ABDUZINDO:
		vel_atual *= 0.35

	if is_instance_valid(player_ref) and player_ref.global_position.x >= limite_min_x - 80.0 and player_ref.global_position.x <= limite_max_x + 80.0:
		var alvo_x: float = clampf(player_ref.global_position.x, limite_min_x, limite_max_x)
		var diff: float = alvo_x - position.x
		if abs(diff) > 12.0:
			position.x += signf(diff) * vel_atual * delta
	else:
		position.x += _direcao * vel_atual * delta
		if position.x <= limite_min_x:
			position.x = limite_min_x
			_direcao = 1.0
		elif position.x >= limite_max_x:
			position.x = limite_max_x
			_direcao = -1.0

	# Oscilação vertical suave no céu
	position.y = _y_base + sin(_tempo_voo * 3.2) * 10.0

	# Máquina de estados do feixe de luz
	_timer_estado -= delta
	if _timer_estado <= 0.0:
		match _estado:
			EstadoFeixe.BUSCANDO:
				_estado = EstadoFeixe.ALERTA
				_timer_estado = duracao_alerta
			EstadoFeixe.ALERTA:
				_estado = EstadoFeixe.ABDUZINDO
				_timer_estado = duracao_feixe
			EstadoFeixe.ABDUZINDO:
				_estado = EstadoFeixe.BUSCANDO
				_timer_estado = duracao_busca
		_aplicar_visual_estado()

	# Efeito piscante durante o alerta
	if _estado == EstadoFeixe.ALERTA and is_instance_valid(feixe_visual):
		feixe_visual.color.a = 0.22 + abs(sin(_tempo_voo * 18.0)) * 0.26

	if _estado == EstadoFeixe.ABDUZINDO and _jogador_no_feixe:
		jogador_capturado.emit(self)


func _aplicar_visual_estado() -> void:
	if not is_instance_valid(feixe_visual):
		return
	match _estado:
		EstadoFeixe.BUSCANDO:
			feixe_visual.color = Color(0.45, 0.85, 1.0, 0.14)
			if is_instance_valid(luz_ovni):
				luz_ovni.color = Color(0.55, 0.9, 1.0, 1.0)
				luz_ovni.energy = 0.95
		EstadoFeixe.ALERTA:
			feixe_visual.color = Color(1.0, 0.86, 0.3, 0.32)
			if is_instance_valid(luz_ovni):
				luz_ovni.color = Color(1.0, 0.84, 0.35, 1.0)
				luz_ovni.energy = 1.35
		EstadoFeixe.ABDUZINDO:
			feixe_visual.color = Color(0.32, 1.0, 0.72, 0.56)
			if is_instance_valid(luz_ovni):
				luz_ovni.color = Color(0.38, 1.0, 0.75, 1.0)
				luz_ovni.energy = 1.95


func _on_feixe_entered(body: Node2D) -> void:
	if body.is_in_group("player") or body.name == "CharacterBody2D":
		_jogador_no_feixe = true


func _on_feixe_exited(body: Node2D) -> void:
	if body.is_in_group("player") or body.name == "CharacterBody2D":
		_jogador_no_feixe = false
