extends FaseTopDownBase
## Fase 1: Dragão do Mar e a Greve dos Jangadeiros (Fortaleza • 1881–1884)
## Fiel ao STORYTELLING.pdf: atuação nos bastidores do porto de Fortaleza —
## entregar mensagens secretas entre os jangadeiros abolicionistas, sabotar as amarras
## dos barcos dos traficantes, criar confusão/jogar pedras para distrair os guardas
## e celebrar a liberdade do Ceará (Terra da Luz, 25 de março de 1884).


func _ready() -> void:
	id_fase = "fase_1"
	quadro_retorno_id = "jangadeiros"
	titulo_fase = "Fase 1: Dragão do Mar • Fortaleza (1881–1884)"
	subtitulo_objetivo = "Ações nos Bastidores do Porto"
	total_objetivos = 3
	ponto_seguro_stealth = Vector2(240, 860)
	texto_abertura_autor = "Diário Mágico • Porto de Fortaleza, 1881"
	falas_abertura = PackedStringArray([
		"O quadro te transportou para os bastidores do Porto de Fortaleza! O jangadeiro Francisco José do Nascimento — o Dragão do Mar — está organizando a greve dos jangadeiros.",
		"Fale com o Dragão do Mar perto do cais para ajudar nos bastidores: entregue a mensagem secreta aos jangadeiros, sabote as amarras do barco traficante e crie confusão perto da alfândega para distrair os guardas!"
	])
	super._ready()


func _verificar_conclusao_objetivos() -> void:
	super._verificar_conclusao_objetivos()
	if _objetivos_concluidos >= total_objetivos:
		iniciar_dialogo(
			"Festa na Praça • 25 de Março de 1884",
			[
				"Sinos tocam por toda Fortaleza e Redenção! Com as amarras sabotadas, os guardas distraídos e os jangadeiros unidos, o porto fechou de vez ao tráfico de escravizados!",
				"O povo toma a praça em festa: em 25 de março de 1884, o Ceará torna-se a primeira província livre do Brasil — a Terra da Luz!",
				"O Portal Dourado na calçada do porto já está aberto. Aperte [ E ] nele para voltar ao Museu com essa memória viva!"
			]
		)
