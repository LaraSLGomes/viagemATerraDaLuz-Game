extends CharacterBody2D
class_name EstudanteFigurante
## Estudante Figurante do Museu
## Utiliza o componente modular AvatarVisual com combinações aleatórias de cores/cabelos
## e IA de comportamento: andar entre pontos de interesse, parar para admirar quadros e conversar.

const VELOCIDADE_PASSO: float = 90.0

@export var limite_min_x: float = 200.0
@export var limite_max_x: float = 5200.0
@export var sexo_npc: String = "masculino"
@export var estilo_cabelo_npc: String = "curto"

enum Estado { IDLE_CONTEMPLANDO, ANDANDO, CONVERSANDO }

var _estado_atual: Estado = Estado.IDLE_CONTEMPLANDO
var _tempo_no_estado: float = 0.0
var _duracao_estado: float = 3.0
var _direcao_movimento: float = 1.0

var avatar_visual: Node2D = null


func _ready() -> void:
	# Instancia o AvatarVisual com parâmetros únicos para este figurante
	var cena_avatar: PackedScene = load("res://cenas/AvatarVisual.tscn")
	if cena_avatar:
		avatar_visual = cena_avatar.instantiate() as Node2D
		avatar_visual.scale = Vector2(0.36, 0.36)
		avatar_visual.position = Vector2(0, 0)
		add_child(avatar_visual)
		_gerar_aparencia_aleatoria()
	
	_trocar_para_idle()


func _gerar_aparencia_aleatoria() -> void:
	if not is_instance_valid(avatar_visual):
		return
		
	var paletas_pele: Array[Color] = [
		Color(0.96, 0.82, 0.72),
		Color(0.85, 0.68, 0.54),
		Color(0.65, 0.45, 0.32),
		Color(0.42, 0.28, 0.18),
		Color(0.28, 0.18, 0.12)
	]
	
	var paletas_cabelo: Array[Color] = [
		Color(0.12, 0.10, 0.10),
		Color(0.28, 0.18, 0.12),
		Color(0.45, 0.28, 0.15),
		Color(0.72, 0.52, 0.25),
		Color(0.62, 0.25, 0.15)
	]
	
	var estilos_menino: Array[String] = ["curto", "ondulado", "longo", "crespo_curto", "crespo_grande"]
	var estilos_menina: Array[String] = ["curto", "ondulado", "longo", "crespo_curto", "crespo_grande"]
	
	var cores_roupa: Array[Color] = [
		Color(0.82, 0.22, 0.20),
		Color(0.20, 0.45, 0.78),
		Color(0.22, 0.65, 0.35),
		Color(0.90, 0.70, 0.15),
		Color(0.55, 0.25, 0.65),
		Color(0.85, 0.85, 0.88),
		Color(0.25, 0.25, 0.28)
	]
	
	var s: String = sexo_npc
	if s == "" or s == "aleatorio":
		s = "masculino" if randf() > 0.5 else "feminina"
		
	var estilo: String = estilo_cabelo_npc
	if estilo == "" or estilo == "aleatorio":
		var lista: Array[String] = estilos_menino if s == "masculino" else estilos_menina
		estilo = lista[randi() % lista.size()]
		
	var config: Dictionary = {
		"sexo": s,
		"estilo_cabelo": estilo,
		"cor_pele": paletas_pele[randi() % paletas_pele.size()],
		"cor_cabelo": paletas_cabelo[randi() % paletas_cabelo.size()],
		"cor_blusa": cores_roupa[randi() % cores_roupa.size()],
		"cor_calca": cores_roupa[randi() % cores_roupa.size()],
		"cor_sapato": cores_roupa[randi() % cores_roupa.size()],
		"cor_mochila": cores_roupa[randi() % cores_roupa.size()]
	}
	
	if avatar_visual.has_method("aplicar_configuracao"):
		avatar_visual.aplicar_configuracao(config)


func _physics_process(delta: float) -> void:
	_tempo_no_estado += delta
	
	# Transições periódicas de IA
	if _tempo_no_estado >= _duracao_estado:
		_escolher_novo_estado()
		
	match _estado_atual:
		Estado.ANDANDO:
			velocity.x = _direcao_movimento * VELOCIDADE_PASSO
			# Checa limites da galeria
			if global_position.x <= limite_min_x:
				_direcao_movimento = 1.0
			elif global_position.x >= limite_max_x:
				_direcao_movimento = -1.0
				
			if is_instance_valid(avatar_visual):
				if avatar_visual.has_method("definir_espelhamento"):
					avatar_visual.definir_espelhamento(_direcao_movimento < 0.0)
				if avatar_visual.has_method("definir_animacao_andando"):
					avatar_visual.definir_animacao_andando(true)
		_:
			velocity.x = move_toward(velocity.x, 0.0, 150.0 * delta)
			if is_instance_valid(avatar_visual):
				if avatar_visual.has_method("definir_animacao_andando"):
					avatar_visual.definir_animacao_andando(false)
					
	move_and_slide()


func _escolher_novo_estado() -> void:
	_tempo_no_estado = 0.0
	if _estado_atual == Estado.ANDANDO:
		_trocar_para_idle()
	else:
		_trocar_para_andando()


func _trocar_para_idle() -> void:
	_estado_atual = Estado.IDLE_CONTEMPLANDO
	_duracao_estado = randf_range(4.0, 9.0)
	# Às vezes fica olhando para a parede (admirando a pintura) ou de frente
	if is_instance_valid(avatar_visual) and avatar_visual.has_method("tocar_animacao"):
		if randf() > 0.4:
			avatar_visual.tocar_animacao("idle_back")
		else:
			avatar_visual.tocar_animacao("idle_front")


func _trocar_para_andando() -> void:
	_estado_atual = Estado.ANDANDO
	_duracao_estado = randf_range(3.0, 7.0)
	_direcao_movimento = 1.0 if randf() > 0.5 else -1.0
	if is_instance_valid(avatar_visual):
		if avatar_visual.has_method("definir_espelhamento"):
			avatar_visual.definir_espelhamento(_direcao_movimento < 0.0)
		if avatar_visual.has_method("definir_animacao_andando"):
			avatar_visual.definir_animacao_andando(true)
