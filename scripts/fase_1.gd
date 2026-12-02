extends FaseTopDownBase
## Fase 1: Dragão do Mar e a Greve dos Jangadeiros (Fortaleza • 1881–1884)
## Reformulada no modelo Top-Down estilo Stardew Valley (mesma arquitetura das Fases 2, 3 e 4).
## Inclui exploração da praia e dos trapiches de Fortaleza, diálogo com Dragão do Mar,
## furtividade leve contra fiscais do porto, coleta de 3 fragmentos históricos com [ E ]
## integrados ao InventoryManager e retorno suave ao Museu.


func _ready() -> void:
	id_fase = "fase_1"
	quadro_retorno_id = "jangadeiros"
	titulo_fase = "Fase 1: Dragão do Mar • Fortaleza (1884)"
	subtitulo_objetivo = "Fragmentos da Abolição no Porto"
	total_objetivos = 3
	ponto_seguro_stealth = Vector2(240, 860)
	mensagem_alerta_stealth = "Um fiscal do porto te viu! Use os caixotes, barris e coqueiros para passar sem ser notado."
	texto_abertura_autor = "Diário Mágico • Porto de Fortaleza, 1884"
	falas_abertura = PackedStringArray([
		"O quadro te transportou para a orla ensolarada de Fortaleza, em 1884, durante a histórica Greve dos Jangadeiros!",
		"Converse com o Dragão do Mar (Chico da Matilde) perto do trapiche, desvie dos fiscais do porto e colete os 3 fragmentos históricos apertando [ E ]!"
	])
	super._ready()
