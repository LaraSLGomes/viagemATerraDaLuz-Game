extends CharacterBody2D
class_name EstudanteFigurante
## Estudante Figurante do Museu da UNIFOR
## Usa AvatarVisual com combinações aleatórias, não é empurrado pelo jogador (colisão isolada)
## e exibe balões de fala curtos e espontâneos de excursão escolar!

const VELOCIDADE_PASSO: float = 82.0
const FONTE_BALAO: FontFile = preload("res://assets/fonts/RevMiniPixel.ttf")

const FALAS_EXCURSAO_PADRAO: Array[String] = [
	"Aff, sem sinal de Wi-Fi aqui...",
	"Que horas vai ser o lanche?",
	"Deixa eu responder essa msg rapidinho...",
	"Minha bateria tá em 12%!",
	"A prof disse que isso cai na prova!",
	"Caramba, o Ceará aboliu antes do Brasil todo!",
	"Olha o detalhe dessas jangadas!",
	"Essa Carta de Alforria é linda demais...",
	"Gente, aquele quadro tá brilhando?!",
	"Ei, não se afasta da turma!",
	"Até que o museu é bem legalzinho...",
	"Vou tirar foto pra colocar no trabalho!",
	"Nossa, 1884 foi muito antes da Lei Áurea!",
	"Cadê a professora Sofia?",
]

@export var limite_min_x: float = 200.0
@export var limite_max_x: float = 5200.0
@export var sexo_npc: String = "masculino"
@export var estilo_cabelo_npc: String = "curto"
@export var falas_personalizadas: PackedStringArray = PackedStringArray()

enum Estado { IDLE_CONTEMPLANDO, ANDANDO, CONVERSANDO }

var _estado_atual: Estado = Estado.IDLE_CONTEMPLANDO
var _tempo_no_estado: float = 0.0
var _duracao_estado: float = 3.0
var _direcao_movimento: float = 1.0

var _balao_panel: PanelContainer = null
var _balao_label: Label = null
var _timer_fala: float = 3.0
var _tempo_exibindo_fala: float = 0.0
var _tween_balao: Tween

var animated_sprite: AnimatedSprite2D = null


var _pos_y_fixa: float = 520.0


func _ready() -> void:
	# Corrige definitivamente o bug de empurrão: figurante não colide com player nem outros corpos
	collision_layer = 0
	collision_mask = 0
	_pos_y_fixa = position.y

	var col_shape: CollisionShape2D = get_node_or_null("CollisionShape2D") as CollisionShape2D
	if is_instance_valid(col_shape):
		col_shape.disabled = true

	animated_sprite = get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D

	_criar_balao_fala()
	_timer_fala = randf_range(2.5, 9.5)
	_trocar_para_idle()


func _criar_balao_fala() -> void:
	_balao_panel = PanelContainer.new()
	_balao_panel.z_index = 15
	_balao_panel.visible = false
	_balao_panel.modulate.a = 0.0
	_balao_panel.position = Vector2(-118, -172)
	_balao_panel.custom_minimum_size = Vector2(236, 32)
	_balao_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(0.98, 0.95, 0.87, 0.94)
	sb.set_border_width_all(2)
	sb.border_color = Color(0.34, 0.22, 0.12, 0.95)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 10.0
	sb.content_margin_right = 10.0
	sb.content_margin_top = 5.0
	sb.content_margin_bottom = 5.0
	_balao_panel.add_theme_stylebox_override("panel", sb)

	_balao_label = Label.new()
	_balao_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_balao_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_balao_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_balao_label.add_theme_font_override("font", FONTE_BALAO)
	_balao_label.add_theme_font_size_override("font_size", 11)
	_balao_label.add_theme_color_override("font_color", Color(0.2, 0.13, 0.08, 1.0))
	_balao_panel.add_child(_balao_label)

	add_child(_balao_panel)


var em_cutscene: bool = false
var _tween_cutscene: Tween


func _physics_process(delta: float) -> void:
	if em_cutscene:
		velocity = Vector2.ZERO
		return

	_tempo_no_estado += delta
	_atualizar_balao_espontaneo(delta)

	if _tempo_no_estado >= _duracao_estado:
		_escolher_novo_estado()

	match _estado_atual:
		Estado.ANDANDO:
			velocity.x = _direcao_movimento * VELOCIDADE_PASSO
			if global_position.x <= limite_min_x:
				_direcao_movimento = 1.0
			elif global_position.x >= limite_max_x:
				_direcao_movimento = -1.0

			if is_instance_valid(animated_sprite):
				animated_sprite.flip_h = _direcao_movimento < 0.0
				if animated_sprite.animation != &"andando":
					animated_sprite.play(&"andando")
		_:
			velocity.x = move_toward(velocity.x, 0.0, 160.0 * delta)
			if is_instance_valid(animated_sprite):
				if animated_sprite.animation != &"idle":
					animated_sprite.play(&"idle")

	# Movimento horizontal limpo sem colisão física (impede empurrão pelo jogador)
	global_position.x = clampf(global_position.x + velocity.x * delta, limite_min_x, limite_max_x)
	position.y = _pos_y_fixa


func iniciar_reuniao_final(alvo_x: float, olhar_para_x: float) -> void:
	em_cutscene = true
	_tempo_exibindo_fala = 0.0
	if is_instance_valid(_balao_panel):
		_balao_panel.visible = false
		_balao_panel.modulate.a = 0.0

	# Se o aluno estiver muito longe no corredor, posiciona logo fora da câmera para entrar andando
	var dist_atual: float = abs(global_position.x - alvo_x)
	if dist_atual > 560.0:
		var lado: float = -1.0 if alvo_x < olhar_para_x else 1.0
		global_position.x = clampf(alvo_x + lado * randf_range(380.0, 520.0), 80.0, 5420.0)

	var indo_esquerda: bool = alvo_x < global_position.x
	if is_instance_valid(animated_sprite):
		animated_sprite.flip_h = indo_esquerda
		animated_sprite.play(&"andando")

	var duracao: float = clampf(abs(global_position.x - alvo_x) / 210.0, 0.85, 2.1)
	if is_instance_valid(_tween_cutscene):
		_tween_cutscene.kill()
	_tween_cutscene = create_tween()
	_tween_cutscene.tween_property(self, "global_position:x", alvo_x, duracao).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_tween_cutscene.tween_callback(func() -> void:
		if is_instance_valid(animated_sprite):
			animated_sprite.flip_h = olhar_para_x < global_position.x
			animated_sprite.play(&"idle")
	)


func exibir_reacao_final(fala: String) -> void:
	if not is_instance_valid(_balao_panel) or not is_instance_valid(_balao_label):
		return
	_balao_label.text = fala
	_balao_panel.visible = true
	_balao_panel.modulate.a = 0.0
	_balao_panel.scale = Vector2(0.85, 0.85)
	if is_instance_valid(_tween_balao):
		_tween_balao.kill()
	_tween_balao = create_tween().set_parallel(true)
	_tween_balao.tween_property(_balao_panel, "modulate:a", 1.0, 0.28)
	_tween_balao.tween_property(_balao_panel, "scale", Vector2.ONE, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _atualizar_balao_espontaneo(delta: float) -> void:
	if _tempo_exibindo_fala > 0.0:
		_tempo_exibindo_fala -= delta
		if _tempo_exibindo_fala <= 0.0:
			_esconder_balao()
		return

	_timer_fala -= delta
	if _timer_fala <= 0.0:
		_timer_fala = randf_range(7.0, 15.0)
		_mostrar_balao_aleatorio()


func _mostrar_balao_aleatorio() -> void:
	if not is_instance_valid(_balao_panel) or not is_instance_valid(_balao_label):
		return

	var frase: String = ""
	if falas_personalizadas.size() > 0 and randf() < 0.65:
		frase = falas_personalizadas[randi() % falas_personalizadas.size()]
	else:
		frase = FALAS_EXCURSAO_PADRAO[randi() % FALAS_EXCURSAO_PADRAO.size()]

	_balao_label.text = frase
	_balao_panel.visible = true
	_balao_panel.modulate.a = 0.0
	_tempo_exibindo_fala = randf_range(3.5, 4.8)

	if is_instance_valid(_tween_balao):
		_tween_balao.kill()
	_tween_balao = create_tween()
	_tween_balao.tween_property(_balao_panel, "modulate:a", 1.0, 0.25)


func _esconder_balao() -> void:
	if not is_instance_valid(_balao_panel):
		return
	if is_instance_valid(_tween_balao):
		_tween_balao.kill()
	_tween_balao = create_tween()
	_tween_balao.tween_property(_balao_panel, "modulate:a", 0.0, 0.25)
	_tween_balao.tween_callback(func() -> void: _balao_panel.visible = false)


func _escolher_novo_estado() -> void:
	_tempo_no_estado = 0.0
	if _estado_atual == Estado.ANDANDO:
		_trocar_para_idle()
	else:
		_trocar_para_andando()


func _trocar_para_idle() -> void:
	_estado_atual = Estado.IDLE_CONTEMPLANDO
	_duracao_estado = randf_range(4.0, 8.5)
	if is_instance_valid(animated_sprite):
		animated_sprite.play(&"idle")


func _trocar_para_andando() -> void:
	_estado_atual = Estado.ANDANDO
	_duracao_estado = randf_range(3.0, 6.5)
	_direcao_movimento = 1.0 if randf() > 0.5 else -1.0
	if is_instance_valid(animated_sprite):
		animated_sprite.flip_h = _direcao_movimento < 0.0
		animated_sprite.play(&"andando")
