extends Node
## Autoload InventoryManager: gerencia itens da Mochila, fragmentos históricos e o Diário Mágico.
## Persiste entre todas as cenas, sincroniza com Global/SaveManager e hospeda a interface MochilaUI (tecla F).

signal inventario_atualizado
signal diario_atualizado
signal item_adicionado(item: Dictionary)
signal mochila_alternada(aberta: bool)

const CENA_MOCHILA_UI: String = "res://cenas/MochilaUI.tscn"

const ITEM_DIARIO_FIXO: Dictionary = {
	"id": "diario_magico",
	"nome": "Diário Mágico",
	"categoria": "Diário",
	"descricao": "Seu caderno mágico de expedições pelo Ceará. Selecione para ler registros históricos das fases concluídas e escrever suas próprias anotações e reflexões.",
	"icone": "res://assets/ui_mochila/diario_magico.png",
	"quantidade": 1,
	"fixo": true,
}

const REGISTROS_FASES_PADRAO: Dictionary = {
	"fase_1": {
		"titulo": "Dragão do Mar e a Greve dos Jangadeiros",
		"periodo": "Fortaleza • 1881–1884",
		"texto": "Francisco José do Nascimento (o Dragão do Mar) e os jangadeiros fecharam o porto de Fortaleza ao embarque de escravizados. Em 25 de março de 1884, o Ceará aboliu a escravidão, tornando-se a Terra da Luz.",
	},
	"fase_2_cariri": {
		"titulo": "Lampião e as Joias do Cariri",
		"periodo": "Chapada do Araripe • 1924–1926",
		"texto": "Entre os platôs e cavernas da Chapada do Araripe, no Cariri cearense, o cangaço marcou a memória do sertão com estratégias de vigia, trilhas escondidas e histórias passadas de geração em geração.",
	},
	"fase_3_patu": {
		"titulo": "O Segredo do Campo do Patu",
		"periodo": "Senador Pompeu • 1932",
		"texto": "Durante a grande seca de 1932, milhares de retirantes foram cercados nos casarões de pedra de Senador Pompeu. A solidariedade e a coragem na busca por água, remédios e liberdade jamais devem ser esquecidas.",
	},
	"fase_4_iracema": {
		"titulo": "A Lenda de Iracema",
		"periodo": "Matas Cearenses • Literatura",
		"texto": "Na obra-prima de José de Alencar, Iracema — a virgem dos lábios de mel — guarda o segredo da Jurema sagrada e simboliza o encontro histórico e poético das raízes indígenas do Ceará.",
	},
	"sidequest_quixada": {
		"titulo": "O Mistério das Luzes de Quixadá",
		"periodo": "Sertão Central • Lenda Popular",
		"texto": "Sob o céu estrelado dos monólitos de Quixadá e da Pedra da Galinha Choca, as histórias sobre clarões misteriosos mostram a imaginação viva e o encanto das noites sertanejas.",
	},
}

var itens: Array[Dictionary] = []
var entradas_diario: Array[Dictionary] = []
var anotacoes_pessoais: Array[Dictionary] = []
var mochila_ui: CanvasLayer = null


func _ready() -> void:
	_garantir_diario_fixo()
	_garantir_entrada_prologo()
	_sincronizar_com_global()
	call_deferred("_instanciar_ui_mochila")


func _instanciar_ui_mochila() -> void:
	if is_instance_valid(mochila_ui):
		return
	if ResourceLoader.exists(CENA_MOCHILA_UI):
		var cena: PackedScene = load(CENA_MOCHILA_UI) as PackedScene
		if cena != null:
			mochila_ui = cena.instantiate() as CanvasLayer
			if is_instance_valid(mochila_ui):
				add_child(mochila_ui)


func _garantir_diario_fixo() -> void:
	for i: int in range(itens.size()):
		if str(itens[i].get("id", "")) == "diario_magico":
			if i != 0:
				var d: Dictionary = itens.pop_at(i)
				itens.push_front(d)
			return
	itens.push_front(ITEM_DIARIO_FIXO.duplicate(true))


func _garantir_entrada_prologo() -> void:
	for e: Dictionary in entradas_diario:
		if str(e.get("id", "")) == "prologo_museu":
			return
	entradas_diario.push_front({
		"id": "prologo_museu",
		"titulo": "Excursão ao Espaço Cultural UNIFOR",
		"periodo": "Prólogo • Presente",
		"texto": "O que parecia apenas uma aula de campo comum virou uma jornada mágica pelas pinturas do museu. Cada quadro guarda memórias vivas da história e da cultura cearense.",
		"tipo": "historia",
	})


func adicionar_item(id_item: String, nome: String, descricao: String = "", categoria: String = "Artefato", icone_path: String = "res://assets/ui_mochila/fragmento_historia.png", quantidade: int = 1) -> void:
	_garantir_diario_fixo()
	if id_item == "diario_magico":
		return

	var icone_final: String = icone_path if (icone_path != "" and ResourceLoader.exists(icone_path)) else "res://assets/ui_mochila/fragmento_historia.png"
	for item: Dictionary in itens:
		if str(item.get("id", "")) == id_item:
			item["quantidade"] = int(item.get("quantidade", 1)) + quantidade
			if descricao != "":
				item["descricao"] = descricao
			_sincronizar_com_global()
			inventario_atualizado.emit()
			item_adicionado.emit(item)
			return

	var novo_item: Dictionary = {
		"id": id_item,
		"nome": nome,
		"categoria": categoria,
		"descricao": descricao if descricao != "" else "Item histórico encontrado durante a expedição pela Terra da Luz.",
		"icone": icone_final,
		"quantidade": maxi(1, quantidade),
		"fixo": false,
	}
	itens.append(novo_item)
	_sincronizar_com_global()
	inventario_atualizado.emit()
	item_adicionado.emit(novo_item)


func remover_item(id_item: String, quantidade: int = 1) -> bool:
	if id_item == "diario_magico":
		return false
	for i: int in range(itens.size()):
		if str(itens[i].get("id", "")) == id_item:
			var nova_qtd: int = int(itens[i].get("quantidade", 1)) - quantidade
			if nova_qtd <= 0:
				itens.remove_at(i)
			else:
				itens[i]["quantidade"] = nova_qtd
			_sincronizar_com_global()
			inventario_atualizado.emit()
			return true
	return false


func possui_item(id_item: String) -> bool:
	for item: Dictionary in itens:
		if str(item.get("id", "")) == id_item:
			return true
	return false


func obter_itens() -> Array[Dictionary]:
	_garantir_diario_fixo()
	return itens


func registrar_descoberta_diario(id_entrada: String, titulo: String, periodo: String, texto: String) -> void:
	for e: Dictionary in entradas_diario:
		if str(e.get("id", "")) == id_entrada:
			return
	entradas_diario.append({
		"id": id_entrada,
		"titulo": titulo,
		"periodo": periodo,
		"texto": texto,
		"tipo": "historia",
	})
	_sincronizar_com_global()
	diario_atualizado.emit()


func sincronizar_fases_concluidas_no_diario() -> void:
	var g: Node = get_node_or_null("/root/Global")
	if not is_instance_valid(g):
		return
	var concluidas: Variant = g.get("fases_concluidas")
	if not (concluidas is Array):
		return
	for fase_id_raw in concluidas:
		var fase_id: String = str(fase_id_raw)
		if REGISTROS_FASES_PADRAO.has(fase_id):
			var reg: Dictionary = REGISTROS_FASES_PADRAO[fase_id] as Dictionary
			registrar_descoberta_diario(
				"fase_" + fase_id,
				str(reg.get("titulo", fase_id)),
				str(reg.get("periodo", "Ceará")),
				str(reg.get("texto", ""))
			)


func adicionar_anotacao_pessoal(titulo: String, texto: String) -> void:
	var titulo_limpo: String = titulo.strip_edges()
	var texto_limpo: String = texto.strip_edges()
	if texto_limpo == "":
		return
	if titulo_limpo == "":
		titulo_limpo = "Reflexão do Viajante"

	var dt: Dictionary = Time.get_datetime_dict_from_system()
	var data_str: String = "%02d/%02d/%04d %02d:%02d" % [
		int(dt.get("day", 1)),
		int(dt.get("month", 1)),
		int(dt.get("year", 2026)),
		int(dt.get("hour", 0)),
		int(dt.get("minute", 0))
	]

	anotacoes_pessoais.append({
		"id": "nota_%d" % Time.get_ticks_msec(),
		"titulo": titulo_limpo,
		"texto": texto_limpo,
		"data": data_str,
		"tipo": "reflexao",
	})
	_sincronizar_com_global()
	diario_atualizado.emit()


func obter_entradas_diario() -> Array[Dictionary]:
	_garantir_entrada_prologo()
	sincronizar_fases_concluidas_no_diario()
	return entradas_diario


func obter_anotacoes_pessoais() -> Array[Dictionary]:
	return anotacoes_pessoais


func limpar_inventario_nova_jornada() -> void:
	itens.clear()
	entradas_diario.clear()
	anotacoes_pessoais.clear()
	_garantir_diario_fixo()
	_garantir_entrada_prologo()
	_sincronizar_com_global()
	inventario_atualizado.emit()
	diario_atualizado.emit()


func exportar_para_save() -> Dictionary:
	_garantir_diario_fixo()
	sincronizar_fases_concluidas_no_diario()
	var itens_copia: Array = []
	for it: Dictionary in itens:
		itens_copia.append(it.duplicate(true))
	var entradas_copia: Array = []
	for e: Dictionary in entradas_diario:
		entradas_copia.append(e.duplicate(true))
	var notas_copia: Array = []
	for n: Dictionary in anotacoes_pessoais:
		notas_copia.append(n.duplicate(true))
	return {
		"itens": itens_copia,
		"entradas_diario": entradas_copia,
		"anotacoes_diario": notas_copia,
	}


func carregar_do_save(mochila_dict: Dictionary) -> void:
	itens.clear()
	entradas_diario.clear()
	anotacoes_pessoais.clear()

	var itens_raw: Variant = mochila_dict.get("itens", [])
	if itens_raw is Array:
		for it in itens_raw:
			if it is Dictionary:
				itens.append((it as Dictionary).duplicate(true))

	var entradas_raw: Variant = mochila_dict.get("entradas_diario", [])
	if entradas_raw is Array:
		for e in entradas_raw:
			if e is Dictionary:
				entradas_diario.append((e as Dictionary).duplicate(true))

	var notas_raw: Variant = mochila_dict.get("anotacoes_diario", [])
	if notas_raw is Array:
		for n in notas_raw:
			if n is Dictionary:
				anotacoes_pessoais.append((n as Dictionary).duplicate(true))

	_garantir_diario_fixo()
	_garantir_entrada_prologo()
	sincronizar_fases_concluidas_no_diario()
	_sincronizar_com_global()
	inventario_atualizado.emit()
	diario_atualizado.emit()


func _sincronizar_com_global() -> void:
	var g: Node = get_node_or_null("/root/Global")
	if not is_instance_valid(g):
		return
	var itens_typed: Array[Dictionary] = []
	for it: Dictionary in itens:
		itens_typed.append(it.duplicate(true))
	g.set("itens_mochila", itens_typed)

	var notas_typed: Array[Dictionary] = []
	for n: Dictionary in anotacoes_pessoais:
		notas_typed.append(n.duplicate(true))
	g.set("anotacoes_diario", notas_typed)


func abrir_mochila_na_aba(abrir_diario: bool = false) -> void:
	_instanciar_ui_mochila()
	if is_instance_valid(mochila_ui) and mochila_ui.has_method("abrir"):
		mochila_ui.call("abrir", abrir_diario)


func esta_aberta() -> bool:
	if is_instance_valid(mochila_ui) and mochila_ui.has_method("esta_aberta"):
		return bool(mochila_ui.call("esta_aberta"))
	return false
