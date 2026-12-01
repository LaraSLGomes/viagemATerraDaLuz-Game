# 🗺️ Guia das Novas Fases Top-Down (Estilo Stardew Valley)

As 3 fases restantes baseadas no **`STORYTELLING.pdf`** foram criadas na branch `feature/ambientes-fases-2-3-4` com arquitetura **Top-Down 4 direções (sem gravidade, com `y_sort_enabled`)** e utilizando o **`AvatarVisual`** 4x3 customizado do jogador.

---

## 🎮 Como Testar Agora no Godot 4
Abra qualquer uma das cenas abaixo e pressione **`F6`** (Rodar Cena Atual):

1. **Fase 2 — Lampião e as Joias do Cariri (1924–1926):**
   - Cena: `cenas/fase_2_cariri.tscn`
   - Script: `scripts/fase_2_cariri.gd`
   - Ambiente: Chapada do Araripe / Caatinga, fogueira do acampamento, gruta do Cariri, Olheiro do bando de Massilon Leite, patrulhas da Polícia Volante com cone de visão, Mirante de assobio de pássaro, Suprimentos e Baú de Joias.

2. **Fase 3 — O Segredo do Patu (1932 — Senador Pompeu):**
   - Cena: `cenas/fase_3_patu.tscn`
   - Script: `scripts/fase_3_patu.gd`
   - Ambiente: Campo de Concentração do Patu ao entardecer, 3 Casarões Ingleses de pedra, abrigos de retirantes, cercas de arame farpado com frestas de passagem furtiva, guardas patrulhando com lanternas, Água Limpa, Caixa de Remédios, Chave do Portão e fuga pelos trilhos de ferro.

3. **Fase 4 (Side Quest 1) — A Lenda de Iracema:**
   - Cena: `cenas/fase_4_iracema.tscn`
   - Script: `scripts/fase_4_iracema.gd`
   - Ambiente: Matas cearenses com árvores da Jurema, carnaúbas, Lagoa de Iracema, vagalumes, Guerreiro Martim, Pedra do Enigma, Flor Rara da Jurema, Água da Lagoa, Mel Silvestre e Iracema na clareira sagrada.

---

## 🧩 Arquitetura Modular Reutilizável
Para facilitar a criação de puzzles extras (incluindo a *Side Quest 2: Luzes de Quixadá*), todos os componentes top-down são sub-cenas prontas:

- **`cenas/PlayerTopDown.tscn` + `scripts/player_topdown.gd`**:
  Movimentação 4 direções (`WASD` / Setas), `y_sort_enabled` com colisão nos pés, poeira de passos, SFX e carregamento automático do avatar customizado do `Global`.
- **`cenas/InterativoTopDown.tscn` + `scripts/InterativoTopDown.gd`**:
  Sub-cena configurável no Inspector para criar novos **NPCs**, **Objetivos/Colecionáveis**, **Pistas/Enigmas** ou **Portais** sem precisar escrever código novo.
- **`cenas/PatrulhaTopDown.tscn` + `scripts/PatrulhaTopDown.gd`**:
  Guarda/patrulheiro com lista de `pontos_patrulha`, lanterna `PointLight2D` e cone de visão configuráveis.
- **`cenas/HUDFaseTopDown.tscn` + `scripts/FaseTopDownBase.gd`**:
  HUD, caixa de diálogo com efeito máquina de escrever, contagem de objetivos, alerta de stealth, `options_menu` e retorno automático ao Museu salvando `Global.fases_concluidas` e `Global.quadro_retorno_id`.

---

## 🔗 Como Conectar ao Museu (Sem Conflito de Merge)
Esta branch **não alterou** `cenas/museu_fase.tscn` nem `scripts/museu_fase.gd` para evitar conflito com quem está ajustando o Museu.  
Quando fizerem o merge na `main`, basta conectar os portais dos quadros do Museu para:
- `res://cenas/fase_2_cariri.tscn`
- `res://cenas/fase_3_patu.tscn`
- `res://cenas/fase_4_iracema.tscn`
