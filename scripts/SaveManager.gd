extends Node
## Autoload SaveManager: gerencia salvamento e carregamento real em JSON (3 slots).
## Arquivos gravados em: user://save_slot_1.json, user://save_slot_2.json, user://save_slot_3.json

signal jogo_salvo(slot_id: int, sucesso: bool)
signal jogo_carregado(slot_id: int, sucesso: bool)
signal save_excluido(slot_id: int)

const TOTAL_SLOTS: int = 3
const CAMINHO_TEMPLATE: String = "user://save_slot_%d.json"
const VERSAO_SAVE: int = 1


func obter_caminho_slot(slot_id: int) -> String:
	var id_valido: int = clampi(slot_id, 1, TOTAL_SLOTS)
	return CAMINHO_TEMPLATE % id_valido


func existe_save(slot_id: int) -> bool:
	return FileAccess.file_exists(obter_caminho_slot(slot_id))


func obter_primeiro_slot_livre() -> int:
	for i: int in range(1, TOTAL_SLOTS + 1):
		if not existe_save(i):
			return i
	return 1


func salvar_jogo(slot_id: int = -1) -> bool:
	var g: Node = _obter_global()
	if not is_instance_valid(g):
		push_error("SaveManager: Autoload Global não encontrado.")
		jogo_salvo.emit(slot_id, false)
		return false

	var id_alvo: int = slot_id if slot_id >= 1 and slot_id <= TOTAL_SLOTS else clampi(int(g.get("slot_ativo")), 1, TOTAL_SLOTS)
	g.set("slot_ativo", id_alvo)

	# Detecta cena atual real para restaurar exatamente o local salvo
	var cena_atual: Node = get_tree().current_scene
	var cena_path: String = str(g.get("cena_atual_path"))
	var fase_atual_id: String = str(g.get("fase_atual"))
	if is_instance_valid(cena_atual) and cena_atual.scene_file_path != "":
		var caminho_detectado: String = cena_atual.scene_file_path
		if not caminho_detectado.contains("title_screen") and not caminho_detectado.contains("personagens"):
			cena_path = caminho_detectado
			fase_atual_id = _inferir_id_fase_por_cena(caminho_detectado, fase_atual_id)
			g.set("cena_atual_path", cena_path)
			g.set("fase_atual", fase_atual_id)

	var dt: Dictionary = Time.get_datetime_dict_from_system()
	var data_formatada: String = "%02d/%02d/%04d %02d:%02d" % [
		int(dt.get("day", 1)),
		int(dt.get("month", 1)),
		int(dt.get("year", 2026)),
		int(dt.get("hour", 0)),
		int(dt.get("minute", 0))
	]

	var fases_arr: Array = []
	var fases_orig: Variant = g.get("fases_concluidas")
	if fases_orig is Array:
		for f in fases_orig:
			fases_arr.append(str(f))

	var mochila_export: Dictionary = {}
	var inv: Node = _obter_inventory_manager()
	if is_instance_valid(inv) and inv.has_method("exportar_para_save"):
		mochila_export = inv.call("exportar_para_save")
	else:
		var itens_arr: Array = []
		var itens_orig: Variant = g.get("itens_mochila")
		if itens_orig is Array:
			for item in itens_orig:
				if item is Dictionary:
					itens_arr.append((item as Dictionary).duplicate(true))
		var diario_arr: Array = []
		var diario_orig: Variant = g.get("anotacoes_diario")
		if diario_orig is Array:
			for nota in diario_orig:
				if nota is Dictionary:
					diario_arr.append((nota as Dictionary).duplicate(true))
		mochila_export = {
			"itens": itens_arr,
			"entradas_diario": [],
			"anotacoes_diario": diario_arr,
		}

	var tempo_seg: float = float(g.get("tempo_jogo_segundos"))
	var tempo_fmt: String = g.call("obter_tempo_formatado", tempo_seg) if g.has_method("obter_tempo_formatado") else "00h 00m"
	var nome_fase_legivel: String = g.call("obter_nome_legivel_fase", fase_atual_id) if g.has_method("obter_nome_legivel_fase") else fase_atual_id

	# Captura posição atual do jogador na cena (se existir)
	var tem_pos_jogador: bool = false
	var pos_jogador: Vector2 = Vector2.ZERO
	var player_no: Node = _encontrar_jogador_atual()
	if player_no is Node2D:
		pos_jogador = (player_no as Node2D).global_position
		tem_pos_jogador = true
		g.set("posicao_jogador_salva", pos_jogador)

	var dados: Dictionary = {
		"versao_save": VERSAO_SAVE,
		"slot_id": id_alvo,
		"data_hora": data_formatada,
		"tempo_jogo_segundos": tempo_seg,
		"tempo_formatado": tempo_fmt,
		"personagem": {
			"nome": str(g.get("nome_personagem")),
			"sexo": str(g.get("sexo")),
			"estilo_cabelo": str(g.get("estilo_cabelo")),
			"indices": {
				"pele": int(g.get("idx_pele")),
				"cabelo_cor": int(g.get("idx_cabelo_cor")),
				"cabelo_estilo": int(g.get("idx_cabelo_estilo")),
				"blusa": int(g.get("idx_blusa")),
				"calca": int(g.get("idx_calca")),
				"sapato": int(g.get("idx_sapato")),
				"mochila": int(g.get("idx_mochila")),
			},
			"cores": {
				"pele": _cor_para_hex(g.get("cor_pele")),
				"cabelo": _cor_para_hex(g.get("cor_cabelo")),
				"blusa": _cor_para_hex(g.get("cor_blusa")),
				"calca": _cor_para_hex(g.get("cor_calca")),
				"sapato": _cor_para_hex(g.get("cor_sapato")),
				"mochila": _cor_para_hex(g.get("cor_mochila")),
			}
		},
		"progresso": {
			"fase_atual": fase_atual_id,
			"fase_nome": nome_fase_legivel,
			"cena_atual_path": cena_path,
			"quadro_retorno_id": str(g.get("quadro_retorno_id")),
			"intro_museu_concluida": bool(g.get("intro_museu_concluida")),
			"tem_posicao_jogador": tem_pos_jogador,
			"posicao_x": pos_jogador.x,
			"posicao_y": pos_jogador.y,
			"fases_concluidas": fases_arr,
		},
		"mochila": mochila_export
	}

	var caminho: String = obter_caminho_slot(id_alvo)
	var arquivo: FileAccess = FileAccess.open(caminho, FileAccess.WRITE)
	if arquivo == null:
		push_error("SaveManager: erro ao abrir '%s' para escrita (código %d)." % [caminho, FileAccess.get_open_error()])
		jogo_salvo.emit(id_alvo, false)
		return false

	arquivo.store_string(JSON.stringify(dados, "\t"))
	arquivo.close()
	print("SaveManager: jogo salvo com sucesso em %s" % ProjectSettings.globalize_path(caminho))
	jogo_salvo.emit(id_alvo, true)
	return true


func ler_resumo_slot(slot_id: int) -> Dictionary:
	var id_valido: int = clampi(slot_id, 1, TOTAL_SLOTS)
	var caminho: String = obter_caminho_slot(id_valido)
	if not FileAccess.file_exists(caminho):
		return {
			"id": id_valido,
			"ocupado": false,
		}

	var arquivo: FileAccess = FileAccess.open(caminho, FileAccess.READ)
	if arquivo == null:
		return {"id": id_valido, "ocupado": false}

	var conteudo: String = arquivo.get_as_text()
	arquivo.close()

	var parsed: Variant = JSON.parse_string(conteudo)
	if not (parsed is Dictionary):
		return {"id": id_valido, "ocupado": false}

	var dados: Dictionary = parsed as Dictionary
	var pers: Dictionary = dados.get("personagem", {}) as Dictionary
	var prog: Dictionary = dados.get("progresso", {}) as Dictionary
	var moch: Dictionary = dados.get("mochila", {}) as Dictionary

	var fases_conc: Array = prog.get("fases_concluidas", []) as Array
	var itens_moch: Array = moch.get("itens", []) as Array
	var fase_id: String = str(prog.get("fase_atual", "museu_introducao"))
	var g: Node = _obter_global()
	var fase_nome: String = str(prog.get("fase_nome", ""))
	if fase_nome == "" and is_instance_valid(g) and g.has_method("obter_nome_legivel_fase"):
		fase_nome = g.call("obter_nome_legivel_fase", fase_id)

	return {
		"id": id_valido,
		"ocupado": true,
		"nome": str(pers.get("nome", "Viajante")),
		"sexo": str(pers.get("sexo", "masculino")),
		"fase_id": fase_id,
		"fase": fase_nome if fase_nome != "" else "Museu da UNIFOR • Hub",
		"cena_path": str(prog.get("cena_atual_path", "")),
		"fases_concluidas_qtd": fases_conc.size(),
		"itens_mochila_qtd": itens_moch.size(),
		"data": str(dados.get("data_hora", "--/--/---- --:--")),
		"tempo": str(dados.get("tempo_formatado", "00h 00m")),
		"dados_completos": dados,
	}


func listar_slots() -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	for i: int in range(1, TOTAL_SLOTS + 1):
		lista.append(ler_resumo_slot(i))
	return lista


func carregar_jogo(slot_id: int) -> Dictionary:
	var resumo: Dictionary = ler_resumo_slot(slot_id)
	if not bool(resumo.get("ocupado", false)):
		jogo_carregado.emit(slot_id, false)
		return {"sucesso": false, "cena_path": ""}

	var g: Node = _obter_global()
	if not is_instance_valid(g):
		jogo_carregado.emit(slot_id, false)
		return {"sucesso": false, "cena_path": ""}

	var dados: Dictionary = resumo.get("dados_completos", {}) as Dictionary
	var pers: Dictionary = dados.get("personagem", {}) as Dictionary
	var indices: Dictionary = pers.get("indices", {}) as Dictionary
	var cores: Dictionary = pers.get("cores", {}) as Dictionary
	var prog: Dictionary = dados.get("progresso", {}) as Dictionary
	var moch: Dictionary = dados.get("mochila", {}) as Dictionary

	# Restaurar personagem e aparência
	g.set("nome_personagem", str(pers.get("nome", "Bento")))
	g.set("sexo", str(pers.get("sexo", "masculino")))
	g.set("estilo_cabelo", str(pers.get("estilo_cabelo", "curto")))

	g.set("idx_pele", int(indices.get("pele", 1)))
	g.set("idx_cabelo_cor", int(indices.get("cabelo_cor", 1)))
	g.set("idx_cabelo_estilo", int(indices.get("cabelo_estilo", 0)))
	g.set("idx_blusa", int(indices.get("blusa", 0)))
	g.set("idx_calca", int(indices.get("calca", 0)))
	g.set("idx_sapato", int(indices.get("sapato", 0)))
	g.set("idx_mochila", int(indices.get("mochila", 0)))

	var cor_blusa_restaurada: Color = _hex_para_cor(str(cores.get("blusa", "")), Color(0.85, 0.15, 0.15, 1.0))
	g.set("cor_pele", _hex_para_cor(str(cores.get("pele", "")), Color(0.92, 0.76, 0.62, 1.0)))
	g.set("cor_cabelo", _hex_para_cor(str(cores.get("cabelo", "")), Color(0.22, 0.14, 0.08, 1.0)))
	g.set("cor_blusa", cor_blusa_restaurada)
	g.set("cor_roupa", cor_blusa_restaurada)
	g.set("cor_calca", _hex_para_cor(str(cores.get("calca", "")), Color(0.15, 0.35, 0.75, 1.0)))
	g.set("cor_sapato", _hex_para_cor(str(cores.get("sapato", "")), Color(0.95, 0.85, 0.20, 1.0)))
	g.set("cor_mochila", _hex_para_cor(str(cores.get("mochila", "")), Color(0.20, 0.70, 0.25, 1.0)))

	# Restaurar progresso
	var fase_id: String = str(prog.get("fase_atual", "museu_introducao"))
	g.set("slot_ativo", clampi(slot_id, 1, TOTAL_SLOTS))
	g.set("tempo_jogo_segundos", float(dados.get("tempo_jogo_segundos", 0.0)))
	g.set("fase_atual", fase_id)
	g.set("quadro_retorno_id", str(prog.get("quadro_retorno_id", "")))
	g.set("intro_museu_concluida", bool(prog.get("intro_museu_concluida", false)))

	var tem_pos: bool = bool(prog.get("tem_posicao_jogador", false))
	if tem_pos:
		g.set("posicao_jogador_salva", Vector2(float(prog.get("posicao_x", 0.0)), float(prog.get("posicao_y", 0.0))))
		g.set("restaurar_posicao_salva", true)
	else:
		g.set("restaurar_posicao_salva", false)

	var fases_typed: Array[String] = []
	for f in (prog.get("fases_concluidas", []) as Array):
		fases_typed.append(str(f))
	g.set("fases_concluidas", fases_typed)

	# Restaurar mochila e diário no Global e no InventoryManager
	var itens_typed: Array[Dictionary] = []
	for it in (moch.get("itens", []) as Array):
		if it is Dictionary:
			itens_typed.append((it as Dictionary).duplicate(true))
	g.set("itens_mochila", itens_typed)

	var diario_typed: Array[Dictionary] = []
	for nota in (moch.get("anotacoes_diario", []) as Array):
		if nota is Dictionary:
			diario_typed.append((nota as Dictionary).duplicate(true))
	g.set("anotacoes_diario", diario_typed)

	var inv: Node = _obter_inventory_manager()
	if is_instance_valid(inv) and inv.has_method("carregar_do_save"):
		inv.call("carregar_do_save", moch)

	# Resolver cena de destino com fallback seguro
	var cena_destino: String = str(prog.get("cena_atual_path", ""))
	if cena_destino == "" or not ResourceLoader.exists(cena_destino):
		if g.has_method("obter_caminho_cena_fase"):
			cena_destino = g.call("obter_caminho_cena_fase", fase_id)
		else:
			cena_destino = "res://cenas/museu_fase.tscn"

	g.set("cena_atual_path", cena_destino)
	print("SaveManager: slot %d carregado -> cena '%s'" % [slot_id, cena_destino])
	jogo_carregado.emit(slot_id, true)
	return {"sucesso": true, "cena_path": cena_destino}


func excluir_save(slot_id: int) -> bool:
	var id_valido: int = clampi(slot_id, 1, TOTAL_SLOTS)
	var nome_arquivo: String = "save_slot_%d.json" % id_valido
	var dir: DirAccess = DirAccess.open("user://")
	if dir == null:
		return false
	if dir.file_exists(nome_arquivo):
		var err: Error = dir.remove(nome_arquivo)
		if err == OK:
			save_excluido.emit(id_valido)
			return true
		return false
	save_excluido.emit(id_valido)
	return true


func _obter_global() -> Node:
	if has_node("/root/Global"):
		return get_node("/root/Global")
	return null


func _obter_inventory_manager() -> Node:
	var inv: Node = get_node_or_null("/root/InventoryManager")
	if is_instance_valid(inv):
		return inv
	var script_inv: Script = load("res://scripts/InventoryManager.gd") as Script
	if script_inv != null:
		var novo: Node = script_inv.new()
		novo.name = "InventoryManager"
		get_tree().root.add_child(novo)
		return novo
	return null


func _encontrar_jogador_atual() -> Node:
	var no_grupo: Node = get_tree().get_first_node_in_group("player")
	if is_instance_valid(no_grupo):
		return no_grupo
	var cena: Node = get_tree().current_scene
	if is_instance_valid(cena):
		for nome: String in ["PlayerTopDown", "PlayerMuseu", "PlayerFase1", "CharacterBody2D"]:
			var achado: Node = cena.find_child(nome, true, false)
			if is_instance_valid(achado):
				return achado
	return null


func _cor_para_hex(valor: Variant) -> String:
	if valor is Color:
		return "#" + (valor as Color).to_html(true)
	return "#ffffffff"


func _hex_para_cor(hex_str: String, fallback: Color) -> Color:
	if hex_str != "" and Color.html_is_valid(hex_str):
		return Color.html(hex_str)
	return fallback


func _inferir_id_fase_por_cena(cena_path: String, fallback: String) -> String:
	var p: String = cena_path.to_lower()
	if p.contains("museu_fase"):
		return "museu_introducao"
	if p.contains("fase_1"):
		return "fase_1"
	if p.contains("fase_2"):
		return "fase_2_cariri"
	if p.contains("fase_3"):
		return "fase_3_patu"
	if p.contains("fase_4"):
		return "fase_4_iracema"
	if p.contains("quixada"):
		return "sidequest_quixada"
	return fallback
