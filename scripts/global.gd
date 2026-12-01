extends Node
## Armazenamento global e persistência do estado do jogador, progresso da aventura e mochila.

# Dados básicos do personagem
var nome_personagem: String = "Bento"
var sexo: String = "masculino" # "masculino" ou "feminina"
var estilo_cabelo: String = "curto" # "curto", "longo", "ondulado", "crespo_baixo", "crespo_volumoso"

# Índices selecionados na tela de criação
var idx_pele: int = 1
var idx_cabelo_cor: int = 1
var idx_cabelo_estilo: int = 0
var idx_blusa: int = 0
var idx_calca: int = 0
var idx_sapato: int = 0
var idx_mochila: int = 0

# Cores selecionadas (6 cores para o Shader de Palette Swap)
var cor_pele: Color = Color(0.92, 0.76, 0.62, 1.0)
var cor_cabelo: Color = Color(0.22, 0.14, 0.08, 1.0)
var cor_blusa: Color = Color(0.85, 0.15, 0.15, 1.0)
var cor_calca: Color = Color(0.15, 0.35, 0.75, 1.0)
var cor_roupa: Color = Color(0.85, 0.15, 0.15, 1.0) # Retrocompatibilidade
var cor_sapato: Color = Color(0.95, 0.85, 0.20, 1.0)
var cor_mochila: Color = Color(0.20, 0.70, 0.25, 1.0)

# Caminhos exatos das texturas (se necessário para retrocompatibilidade)
var textura_corpo: String = ""
var textura_cabelo: String = ""
var textura_blusa: String = ""
var textura_calca: String = ""
var textura_sapato: String = ""
var textura_mochila: String = ""

# Estado de progresso
var fase_atual: String = "museu_introducao"
var cena_atual_path: String = "res://cenas/museu_fase.tscn"
var slot_ativo: int = 1
var tempo_jogo_segundos: float = 0.0
var quadro_retorno_id: String = ""
var fases_concluidas: Array[String] = []
var intro_museu_concluida: bool = false
var posicao_jogador_salva: Vector2 = Vector2.ZERO
var restaurar_posicao_salva: bool = false

# Inventário da Mochila e anotações do Diário (usados no Save e na Etapa 4)
var itens_mochila: Array[Dictionary] = []
var anotacoes_diario: Array[Dictionary] = []

const MAPA_CENAS_FASES: Dictionary = {
	"museu_introducao": "res://cenas/museu_fase.tscn",
	"museu": "res://cenas/museu_fase.tscn",
	"fase_1": "res://cenas/fase_1.tscn",
	"fase_2_cariri": "res://cenas/fase_2_cariri.tscn",
	"fase_3_patu": "res://cenas/fase_3_patu.tscn",
	"fase_4_iracema": "res://cenas/fase_4_iracema.tscn",
	"sidequest_quixada": "res://cenas/sidequest_quixada.tscn",
}

const MAPA_NOMES_FASES: Dictionary = {
	"museu_introducao": "Museu da UNIFOR • Hub",
	"museu": "Museu da UNIFOR • Hub",
	"fase_1": "Fase 1: Dragão do Mar (1881–1884)",
	"fase_2_cariri": "Fase 2: Lampião e as Joias do Cariri (1924)",
	"fase_3_patu": "Fase 3: O Segredo do Patu (1932)",
	"fase_4_iracema": "Lenda Cearense: Iracema",
	"sidequest_quixada": "Mistério das Luzes de Quixadá",
}


func _process(delta: float) -> void:
	tempo_jogo_segundos += delta


func obter_tempo_formatado(segundos_override: float = -1.0) -> String:
	var base: float = segundos_override if segundos_override >= 0.0 else tempo_jogo_segundos
	var total_seg: int = int(base)
	var horas: int = total_seg / 3600
	var minutos: int = (total_seg % 3600) / 60
	return "%02dh %02dm" % [horas, minutos]


func obter_caminho_cena_fase(fase_id: String) -> String:
	var caminho: String = str(MAPA_CENAS_FASES.get(fase_id, "res://cenas/museu_fase.tscn"))
	if ResourceLoader.exists(caminho):
		return caminho
	return "res://cenas/museu_fase.tscn"


func obter_nome_legivel_fase(fase_id: String) -> String:
	return str(MAPA_NOMES_FASES.get(fase_id, "Museu da UNIFOR • Hub"))


func resetar_progresso_nova_jornada(novo_slot: int = 1) -> void:
	slot_ativo = clampi(novo_slot, 1, 3)
	fase_atual = "museu_introducao"
	cena_atual_path = "res://cenas/museu_fase.tscn"
	tempo_jogo_segundos = 0.0
	quadro_retorno_id = ""
	intro_museu_concluida = false
	posicao_jogador_salva = Vector2.ZERO
	restaurar_posicao_salva = false
	fases_concluidas.clear()
	itens_mochila.clear()
	anotacoes_diario.clear()


func adicionar_item_mochila(id_item: String, nome: String, descricao: String = "", icone_path: String = "", quantidade: int = 1) -> void:
	for item: Dictionary in itens_mochila:
		if str(item.get("id", "")) == id_item:
			item["quantidade"] = int(item.get("quantidade", 1)) + quantidade
			return
	itens_mochila.append({
		"id": id_item,
		"nome": nome,
		"descricao": descricao,
		"icone": icone_path,
		"quantidade": quantidade,
	})
