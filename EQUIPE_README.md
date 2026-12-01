# 🚀 Guia Oficial de Desenvolvimento Colaborativo & Status do Projeto
**Viagem à Terra da Luz (Godot 4)**  
**Equipe:** Ana Karolina, André Lima, Lara Stephanny, Lidia Araújo  
**Fonte Oficial de Narrativa:** [`STORYTELLING.pdf`](STORYTELLING.pdf) *(sempre consultar antes de criar cenas, NPCs ou diálogos!)*

---

## 1. 📖 Resumo Oficial da História ([`STORYTELLING.pdf`](STORYTELLING.pdf))

> ⚠️ **Atenção da Equipe e Agentes de IA:** O roteiro oficial do jogo é **exclusivamente** o definido em [`STORYTELLING.pdf`](STORYTELLING.pdf). **Não criar fases fora deste roteiro** (ex: não usar temas antigos provisórios como *Seca de 1877* ou *Padre Cícero*). Os textos dos quadros do Museu também deverão ser atualizados para refletir exatamente as fases oficiais abaixo.

* **Seleção de Gênero & Customização:** Protagonista masculino ou feminino customizável (pele, cabelo, roupas e mochila), com adaptação narrativa.
* **Prólogo (Museu da UNIFOR — Hub):** Durante uma excursão escolar monótona ao museu da UNIFOR, o(a) estudante apático(a) se afasta da turma, distrai-se com o celular, tropeça e cai em direção a uma pintura antiga. Sua mão atravessa a moldura e uma luz ofuscante o(a) puxa para o Ceará do passado.
* **Entre-Fases & Diário Mágico:** Ao concluir um quadro, o(a) protagonista encontra a saída no cenário e retorna aos corredores do Museu (Hub). A partir da 1ª fase, passa a carregar um **Diário Mágico / Glossário**, registrando aventuras e desbloqueando curiosidades sobre lendas e fatos históricos do Ceará.
* **Estilo de Gameplay & Animação:**
  * **Museu (Hub):** Exploração lateral (side-scroller) com quadros interativos, Professora e estudantes.
  * **Fases / Puzzles / Exploração:** Estilo **Top-Down 4 direções (Stardew Valley)** usando o **Avatar customizado 4×3** (`AvatarVisual.tscn` — frente, costas e lado com `y_sort_enabled`).

### 🗺️ Fases Oficiais e Missões Secundárias

| Fase / Missão | Período & Título Oficial | Resumo do Cenário e Papel do Personagem | Status Atual |
|---|---|---|---|
| **Fase 1** | **Dragão do Mar (1881–1884)** | Porto/praia de Fortaleza na greve dos jangadeiros liderada por Francisco José do Nascimento. Entregar mensagens secretas entre jangadeiros, sabotar amarras dos barcos traficantes, distrair guardas e presenciar a festa da abolição (Ceará = Terra da Luz). | ✅ Base reestruturada na `main` (`cenas/fase_1.tscn`) — faltam mecânicas finais de sabotagem/guardas/festa |
| **Fase 2** | **Lampião e as Joias do Cariri (1924–1926)** | Chapada do Araripe / Cariri (caatinga densa, platôs e cavernas). Atuar como olheiro/guia para o bando de Massilon Leite e Lampião: subir nos platôs, vigiar a Polícia Volante, sinalizar com assobios imitando pássaros e rastrear joias/munições nas cavernas. | 🚧 **Ambiente Top-Down criado na branch `feature/ambientes-fases-2-3-4`** (`cenas/fase_2_cariri.tscn`) |
| **Fase 3** | **Segredo do Patu (1932)** | Campo de Concentração do Patu em **Senador Pompeu** (Seca de 1932, casarões ingleses de pedra, cercas de arame farpado, trilhos do trem). Furtividade total (*stealth*): passar sob cercas, coletar água limpa e remédios nos casarões ingleses, ajudar doentes e guiar os retirantes em fuga pelos trilhos. | 🚧 **Ambiente Top-Down criado na branch `feature/ambientes-fases-2-3-4`** (`cenas/fase_3_patu.tscn`) |
| **Side Quest 1** | **A Lenda de Iracema** | Matas cearenses, lagoa e clareira da Jurema. Ajudar o guerreiro Martim perdido e debilitado, desvendar enigmas na mata, coletar ingredientes raros (flores e mel) e levar até Iracema para quebrar o feitiço e receber o Amuleto Nativo. | 🚧 **Ambiente Top-Down criado na branch `feature/ambientes-fases-2-3-4`** (`cenas/fase_4_iracema.tscn`) |
| **Side Quest 2** | **O Mistério das Luzes de Quixadá** | Noite no sertão de Quixadá (monólitos rochosos como a Pedra da Galinha Choca e cactos). Um vaqueiro perdeu seus animais após um clarão no céu; esconder-se atrás de rochas e cactos evitando os feixes de luz de um disco voador, guiar os animais de volta ao curral e encontrar um fragmento alienígena brilhante. | ⬜ A criar (`cenas/sidequest_quixada.tscn`) usando a base Top-Down |
| **Epílogo** | **O Despertar (Final do Jogo)** | Após concluir a jornada com o diário cheio, o(a) protagonista cai de volta no chão do corredor do museu da UNIFOR bem no momento em que a professora chama atenção pela desatenção. Levanta-se segurando o caderno mágico repleto de anotações, sorri para a pintura que antes achava "chata" e corre animado(a) para se juntar à turma. | ⬜ A criar (`cenas/CutsceneFinal.tscn`) + retorno saindo dos quadros já iniciado em `scripts/museu_fase.gd` |

---

## 2. 📋 O que Já Foi Feito no Projeto

### ✅ Na branch `main`:
1. **Personagem & Customização Modular:** Spritesheets 4×3 (frente, lado com `flip_h`, costas), Shader de Palette Swap (6 áreas de cor), 5 cortes de cabelo por gênero e persistência em `scripts/global.gd`.
2. **Museu da UNIFOR (Hub):** Mapa expandido (~5500px), quadros interativos com modal HD, mobiliário modular, estudantes figurantes, portal para a Fase 1 e lógica inicial de retorno saindo da moldura (`quadro_retorno_id` e `fases_concluidas` em `scripts/global.gd` e `scripts/museu_fase.gd`).
3. **Fase 1 (Dragão do Mar):** Reestruturação visual com `ParallaxBackground`, Praia do Peixe, cais modular de madeira, Dragão do Mar NPC, colecionáveis e portal de retorno ao Museu (`cenas/fase_1.tscn`).

### 🚧 Na branch `feature/ambientes-fases-2-3-4` *(NÃO duplicar este trabalho!)*:
1. **Base Modular Top-Down (Estilo Stardew Valley):**
   - `cenas/PlayerTopDown.tscn` + `scripts/player_topdown.gd` (usa o `AvatarVisual.tscn` 4×3 customizado em 4 direções com `y_sort_enabled`, colisão nos pés, poeira e passos).
   - `cenas/InterativoTopDown.tscn` + `scripts/InterativoTopDown.gd` (NPCs, colecionáveis, pistas e portais).
   - `cenas/PatrulhaTopDown.tscn` + `scripts/PatrulhaTopDown.gd` (Polícia Volante e Guardas do Patu com cone de visão e lanterna).
   - `cenas/HUDFaseTopDown.tscn` + `scripts/FaseTopDownBase.gd` (HUD, diálogos, objetivos, stealth e retorno ao Museu).
2. **Ambientes Top-Down Prontos para Teste (`F6`):**
   - `cenas/fase_2_cariri.tscn` (**Fase 2: Lampião e as Joias do Cariri**)
   - `cenas/fase_3_patu.tscn` (**Fase 3: Segredo do Patu — 1932**)
   - `cenas/fase_4_iracema.tscn` (**Side Quest 1: A Lenda de Iracema**)
   - Guia técnico em `FASES_TOPDOWN_GUIA.md` nessa branch.

---

## 3. 👥 Como Trabalhar em Equipe Sem Conflitos no Git (Godot 4)

> ⚠️ **Atenção Máxima:** Arquivos `.tscn` no Godot têm IDs internos. Se duas pessoas alterarem o mesmo `.tscn` ou `.gd` na mesma branch, dará conflito difícil de mesclar.

### As 4 Regras de Ouro:
1. **Nunca commitar direto na `main`:** Crie sempre uma branch para sua tarefa:
   ```bash
   git checkout main
   git pull origin main
   git checkout -b feature/nome-da-tarefa
   ```
2. **Um responsável por arquivo / Sub-cenas isoladas:**
   - **Nunca edite a cena principal de outro colega.** Crie mecânicas novas (minigames, diário mágico, cutscenes, NPCs) em **sub-cenas isoladas** dentro de `cenas/` e depois integre via Pull Request.
3. **Verifique branches existentes antes de começar:**
   ```bash
   git fetch --all
   git branch -a
   ```
   *(Ex: antes de expandir as Fases 2, 3 ou Iracema, aguarde o merge de `feature/ambientes-fases-2-3-4` ou derive dela!)*
4. **Padronização de Assets:**
   - **Nunca use folhas de sprites compostas inteiras como textura de cena.** Fatie cada elemento em PNGs individuais transparentes antes de montar no Godot 2D com `position`, `scale` e `z_index` coerentes.

---

## 4. 🚨 Bugs Conhecidos & Pendências Prioritárias

1. **Bug de Colisão dos Estudantes Figurantes no Museu (`EstudanteFigurante`):**
   - **Problema:** Ao esbarrar nos estudantes figurantes do Museu, o jogador empurra o NPC continuamente pelo cenário.
   - **Onde corrigir:** `cenas/EstudanteFigurante.tscn` e `scripts/EstudanteFigurante.gd` (ajustar `collision_layer`/`collision_mask` e comportamento de parada/desvio).
2. **Alinhamento Visual e Curadoria dos Quadros do Museu (`museu_fase.tscn`):**
   - **Problema:** Alguns móveis/elementos no Museu ainda precisam de ajuste fino de escala/enquadro, e os textos/portais dos quadros precisam ser atualizados para refletir as fases oficiais do [`STORYTELLING.pdf`](STORYTELLING.pdf) (*Dragão do Mar*, *Lampião no Cariri*, *Segredo do Patu 1932*, *Iracema* / *Quixadá*).

---

## 5. 🎯 Tabela de Tarefas Atualizada (Sem Trabalho Duplicado)

| # | Módulo | Tarefa Específica (Alinhada ao `STORYTELLING.pdf`) | Branch Dedicada | Arquivos Exclusivos de Foco | Status |
|---|---|---|---|---|---|
| **T01** | **Física Museu** | Corrigir colisão dos figurantes para não serem empurrados pelo player | `feature/colisao-figurantes-museu` | `cenas/EstudanteFigurante.tscn`<br>`scripts/EstudanteFigurante.gd` | ⬜ Aberta |
| **T02** | **Museu & Quadros** | Ajustar enquadro das mobílias e atualizar os quadros/portais para as fases oficiais do Storytelling | `feature/cenografia-quadros-museu` | `cenas/museu_fase.tscn`<br>`scripts/museu_fase.gd` | ⬜ Aberta |
| **T03** | **Ambientes Top-Down (Fases 2, 3 e Iracema)** | Criar base Top-Down Stardew Valley + ambientes da Fase 2 (Cariri), Fase 3 (Patu 1932) e Side Quest 1 (Iracema) | `feature/ambientes-fases-2-3-4` | `cenas/PlayerTopDown.tscn`, `cenas/fase_2_cariri.tscn`, `cenas/fase_3_patu.tscn`, `cenas/fase_4_iracema.tscn` | 🚧 **Pronta p/ revisão/PR** |
| **T04** | **Side Quest 2 (Quixadá)** | Criar ambiente Top-Down noturno de Quixadá (Pedra da Galinha Choca, cactos, feixes de luz de OVNI, animais de volta ao curral e fragmento brilhante) | `feature/sidequest-luzes-quixada` | `cenas/sidequest_quixada.tscn`<br>`scripts/sidequest_quixada.gd` | ⬜ Aberta *(usar base de T03)* |
| **T05** | **Gameplay Fase 1** | Adicionar mecânicas do Storytelling na Fase 1 (entregar mensagens entre jangadeiros, sabotar amarras dos barcos, distrair guardas com pedras e festa final) | `feature/gameplay-fase1-dragao` | `cenas/fase_1.tscn`<br>`scripts/fase_1.gd`<br>`cenas/MinigameJangada.tscn` | ⬜ Aberta |
| **T06** | **Diário Mágico / Glossário** | Criar interface do Diário Mágico com páginas de aventuras, fragmentos escondidos e curiosidades do Ceará | `feature/diario-magico-glossario` | `cenas/DiarioMagico.tscn`<br>`scripts/DiarioMagico.gd` | ⬜ Aberta |
| **T07** | **Epílogo: O Despertar** | Criar cena final no corredor do Museu (queda do quadro, professora chamando atenção, caderno mágico cheio e sorriso para a pintura) + créditos | `feature/epilogo-o-despertar` | `cenas/CutsceneFinal.tscn`<br>`scripts/CutsceneFinal.gd` | ⬜ Aberta |
| **T08** | **Sonoplastia & Polimento** | Balancear trilhas por fase, sons de passos (areia/madeira/mato), assobios, alertas stealth e botões de UI | `feature/sonoplastia-geral` | `audios/`<br>`cenas/options_menu.tscn` | ⬜ Aberta |
