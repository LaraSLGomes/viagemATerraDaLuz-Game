extends FaseTopDownBase
## Fase 2: Lampião e as Joias do Cariri (1924–1926)
## Ambiente Top-Down (Stardew Valley) na Chapada do Araripe / Caatinga do Cariri.
## Baseado no STORYTELLING.pdf: olheiro/guia do bando, sinal de assobio de pássaro e coleta nas cavernas.

@onready var luz_fogueira: PointLight2D = find_child("LuzFogueira", true, false) as PointLight2D
var _tempo_fogueira: float = 0.0


func _ready() -> void:
	id_fase = "fase_2_cariri"
	quadro_retorno_id = "cariri_lampiao"
	titulo_fase = "Fase 2: Lampião e as Joias do Cariri (1924)"
	subtitulo_objetivo = "Missões na Chapada do Araripe"
	total_objetivos = 3
	ponto_seguro_stealth = Vector2(260, 740)
	mensagem_alerta_stealth = "A Polícia Volante quase te viu! Use os cactos e rochas da chapada como cobertura."
	texto_abertura_autor = "Diário Mágico • Cariri, 1924"
	falas_abertura = PackedStringArray([
		"O quadro te trouxe aos platôs quentes da Chapada do Araripe, no Cariri cearense (1924–1926)!",
		"Como morador do sertão que conhece a caatinga como ninguém, fale com o olheiro perto da fogueira para guiar o bando, assobiar no mirante e rastrear as munições e joias nas cavernas!"
	])
	super._ready()


func _process(delta: float) -> void:
	# Cintilação suave na luz da fogueira do acampamento cangaceiro
	if is_instance_valid(luz_fogueira):
		_tempo_fogueira += delta
		luz_fogueira.energy = 1.25 + sin(_tempo_fogueira * 7.5) * 0.18 + cos(_tempo_fogueira * 13.0) * 0.08
