extends FaseTopDownBase
## Fase 3: Segredo do Patu (1932 — Senador Pompeu)
## Ambiente Top-Down (Stardew Valley) no Campo de Concentração do Patu durante a Seca de 1932.
## Baseado no STORYTELLING.pdf: furtividade sob cercas de arame, casarões ingleses de pedra, água limpa, remédios e fuga pelos trilhos.


func _ready() -> void:
	id_fase = "fase_3_patu"
	quadro_retorno_id = "seca_patu_1932"
	titulo_fase = "Fase 3: O Segredo do Patu (1932)"
	subtitulo_objetivo = "Resgate e Fuga em Senador Pompeu"
	total_objetivos = 3
	ponto_seguro_stealth = Vector2(240, 1020)
	mensagem_alerta_stealth = "Um guarda iluminou o caminho! Espere a lanterna passar e esgueire-se pelas aberturas das cercas."
	texto_abertura_autor = "Diário Mágico • Senador Pompeu, 1932"
	falas_abertura = PackedStringArray([
		"Ano de 1932. Você chegou ao Campo do Patu, erguido junto aos casarões ingleses e aos trilhos do trem durante a grande seca.",
		"Converse com seu familiar perto dos abrigos, passe furtivamente pelas frestas do arame farpado e reúna água limpa, remédios e a chave do portão dos trilhos."
	])
	super._ready()
