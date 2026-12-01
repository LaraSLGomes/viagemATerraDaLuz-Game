extends FaseTopDownBase
## Fase 4 (Side Quest 1): A Lenda de Iracema
## Ambiente Top-Down (Stardew Valley) nas matas cearenses, lagoa e clareira sagrada da Jurema.
## Baseado no STORYTELLING.pdf: ajudar Martim debilitado, desvendar enigmas na mata, coletar ingredientes raros e encontrar Iracema.

@onready var luz_clareira: PointLight2D = find_child("LuzClareiraJurema", true, false) as PointLight2D
var _tempo_brilho: float = 0.0


func _ready() -> void:
	id_fase = "fase_4_iracema"
	quadro_retorno_id = "iracema"
	titulo_fase = "Lenda Cearense: A Mata de Iracema"
	subtitulo_objetivo = "Ingredientes da Bebida da Jurema"
	total_objetivos = 3
	ponto_seguro_stealth = Vector2(260, 720)
	texto_abertura_autor = "Diário Mágico • Matas Cearenses"
	falas_abertura = PackedStringArray([
		"Uma brisa perfumada envolve você: as matas verdes da lenda de Iracema, a virgem dos lábios de mel.",
		"Fale com o guerreiro Martim perto da entrada, colete os 3 ingredientes sagrados (Flor da Jurema, Mel Silvestre e Água da Lagoa) e leve-os até Iracema na clareira!"
	])
	super._ready()


func _process(delta: float) -> void:
	if is_instance_valid(luz_clareira):
		_tempo_brilho += delta
		luz_clareira.energy = 1.15 + sin(_tempo_brilho * 2.2) * 0.18
