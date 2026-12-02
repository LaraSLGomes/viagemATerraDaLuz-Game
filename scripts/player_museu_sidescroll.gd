extends CharacterBody2D
## Controlador do jogador no Museu (Movimentação livre em 4 direções igual às fases)

const SPEED: float = 300.0
const LIMITE_Y_SUPERIOR: float = 430.0
const LIMITE_Y_INFERIOR: float = 610.0

var bloqueado: bool = false
var _ultima_direcao: Vector2 = Vector2.DOWN

@onready var animated_sprite: AnimatedSprite2D = get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
@onready var poeira_passos: CPUParticles2D = get_node_or_null("PoeiraPassos") as CPUParticles2D
var avatar_visual: Node2D = null


func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	add_to_group("player")

	# Instancia o AvatarVisual modular e customizado
	var cena_avatar: PackedScene = load("res://cenas/AvatarVisual.tscn")
	if cena_avatar:
		avatar_visual = cena_avatar.instantiate() as Node2D
		avatar_visual.scale = Vector2(0.38, 0.38)
		avatar_visual.position = Vector2(0, 5)
		add_child(avatar_visual)
		if avatar_visual.has_method("carregar_do_global"):
			avatar_visual.carregar_do_global()
		if avatar_visual.has_method("tocar_animacao"):
			avatar_visual.tocar_animacao("idle_front")

		if is_instance_valid(animated_sprite):
			animated_sprite.visible = false
	else:
		if is_instance_valid(animated_sprite):
			if animated_sprite.sprite_frames.has_animation("personagem parado"):
				animated_sprite.play("personagem parado")


func _physics_process(_delta: float) -> void:
	# Se estiver bloqueado (durante diálogo da professora), cancela input
	if bloqueado:
		velocity = Vector2.ZERO
		move_and_slide()
		_atualizar_animacao()
		return

	# Movimento livre em 4 direções (W/A/S/D e Setas), igual às fases top-down
	var dir_x: float = Input.get_axis("left", "right")
	var dir_y: float = 0.0
	if InputMap.has_action("up") and InputMap.has_action("down"):
		dir_y = Input.get_axis("up", "down")
	else:
		if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
			dir_y -= 1.0
		if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
			dir_y += 1.0

	var direcao := Vector2(dir_x, dir_y)
	if direcao.length() > 1.0:
		direcao = direcao.normalized()

	if direcao != Vector2.ZERO:
		_ultima_direcao = direcao
		velocity = direcao * SPEED
		if dir_x != 0.0 and not is_instance_valid(avatar_visual) and is_instance_valid(animated_sprite):
			animated_sprite.flip_h = dir_x < 0.0
	else:
		velocity = velocity.move_toward(Vector2.ZERO, SPEED * 0.25)

	move_and_slide()

	# Mantém o jogador dentro da faixa transitável do piso da galeria do Museu
	global_position.y = clampf(global_position.y, LIMITE_Y_SUPERIOR, LIMITE_Y_INFERIOR)
	_atualizar_animacao()


func _atualizar_animacao() -> void:
	var em_movimento: bool = velocity.length() > 10.0

	if is_instance_valid(avatar_visual):
		var prefixo: String = "walk" if em_movimento else "idle"
		var dir: Vector2 = _ultima_direcao
		if absf(dir.x) > absf(dir.y):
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

		if is_instance_valid(poeira_passos):
			poeira_passos.emitting = em_movimento
		return

	if not is_instance_valid(animated_sprite):
		return

	if em_movimento:
		if animated_sprite.sprite_frames.has_animation("personagem andando"):
			animated_sprite.play("personagem andando")
		if is_instance_valid(poeira_passos):
			poeira_passos.emitting = true
	else:
		if animated_sprite.sprite_frames.has_animation("personagem parado"):
			animated_sprite.play("personagem parado")
		if is_instance_valid(poeira_passos):
			poeira_passos.emitting = false
