# 🚀 Guia de Desenvolvimento Colaborativo & Status do Projeto
**Viagem à Terra da Luz (Godot 4)**

---

## 1. 📋 O que Já Foi Feito

### 👤 Sistema de Personagem & Customização
- **Spritesheets 4x3:** Substituição dos moldes legados e matrizes 6x6 por matrizes padronizadas 4 colunas × 3 linhas (Baixo, Cima, Direita), com `flip_h` no script para esquerda.
- **Palette Swap Shaders:** Customização de tons de pele (Clara, Média, Escura/Negra) e camisa (Vermelha, Azul, Verde, Amarela).
- **5 Cortes de Cabelo por Gênero:** Cabelos estilizados em spritesheets próprios acompanhando a matriz 4x3.
- **Persistência Global:** [`scripts/global.gd`](file:///home/antigravity/LaraSLGomes/viagemATerraDaLuz-Game/scripts/global.gd) preservando todas as escolhas, dados de avatar e estado de retorno entre cenas.

### 🏛️ Museu da UNIFOR (Área Hub)
- **Cenário Amplo (~5500px):** Galeria ampla com iluminação de spots, CanvasModulate e poeira suspensa.
- **Quadros Históricos Interativos:** Componente modular [`cenas/QuadroHistorico.tscn`](file:///home/antigravity/LaraSLGomes/viagemATerraDaLuz-Game/cenas/QuadroHistorico.tscn) com balão de interação e modal em tela cheia com arte em Alta Definição (HD) e ficha técnica de 4 obras cearenses.
- **Mobiliário Modular Integrado:** Bancos, vitrines históricas, pedestais com estátuas e placas de ala recortados de `assets/Museu Sprites/`.
- **NPCs Visitantes (Estudantes):** Figurantes andando de forma autônoma pelo salão com variações de cabelo, pele e gênero.
- **Portal Histórico dos Jangadeiros:** Efeito luminoso e portal no quadro "Arrasto das Jangadas" que transporta o jogador para a Fase 1.
- **Emergência Triunfal do Quadro:** Lógica integrada em [`scripts/museu_fase.gd`](file:///home/antigravity/LaraSLGomes/viagemATerraDaLuz-Game/scripts/museu_fase.gd) que detecta quando o jogador conclui uma fase histórica e o faz descer suavemente da moldura com fade e partículas douradas.

### 🌊 Fase 1: "Jangadas e Liberdade • 1884 - Dragão do Mar" [REESTRUTURADA]
- **Arquitetura em Parallax Multi-Camadas:**
  - **Camada 0 (Fundo Distante):** Céu ensolarado e luminoso da "Terra da Luz", nuvens costeiras, sol quente de Fortaleza e horizonte do Oceano Atlântico com jangadas ao longe em rolagem lenta (`motion_scale = (0.08, 0)`).
  - **Camada 1 (Mar Médio):** Ondas do mar animadas recortadas sem barras pretas (`mar_ondas_parallax.png`), com rolagem suave contínua (`motion_scale = (0.35, 0)`).
  - **Camada 2 (Jangadas no Horizonte):** Silhuetas de jangadas cearenses navegando ao largo da costa (`motion_scale = (0.55, 0)`).
- **Plano Médio Cenográfico (Praia do Peixe & Cais de Embarque):**
  - **Faixa de Areia Costeira:** Extensão contínua com textura orgânica de areia litorânea, espuma de ondas e pequenas conchas.
  - **Cais de Embarque Modular:** Plataformas com tábuas de madeira autênticas (`cais_plataforma_deck.png`, `cais_deck_longo.png`), suportadas por estacas fincadas na areia/água (`cais_estacas_suporte.png`) e postes com amarras (`cais_poste_amarras.png`), eliminando blocos opacos `ColorRect`.
  - **Jangadas Tradicionais Aportadas:** Jangadas artesanais na areia e ancoradas junto ao cais com vela triangular de algodão.
  - **Barricadas Portuárias Históricas:** Fardos de sacas de café empilhadas e barris de mercadorias paralisados no porto pela greve dos jangadeiros liderada por Chico da Matilde.
- **Primeiro Plano & Interatividade:**
  - **Dragão do Mar NPC (Chico da Matilde):** Posicionado em sua jangada com animação procedural de flutuação nas ondas, diálogo reflexivo e sonoplastia original.
  - **3 Artefatos Colecionáveis:** Chave do Trapiche Alfandegário, Lupa do Historiador e Manifesto Abolicionista de 1884 com flutuação senoidal e iluminação local.
  - **Portal Temporal Dourado:** Vórtice luminoso de saída com partículas ascendentes que salva a conclusão da fase em `Global.fases_concluidas` e direciona o retorno ao Museu da UNIFOR.

---

## 2. 👥 Como Trabalhar em Equipe Sem Conflito no Git (Godot 4)

> ⚠️ **Atenção Máxima:** No Godot, os arquivos `.tscn` (cenas) e `.godot` são arquivos de texto estruturados com IDs internos gerados pelo editor. Se dois desenvolvedores alterarem o mesmo arquivo `.tscn` ou `.gd` simultaneamente na mesma branch, haverá conflito de merge complexo que pode corromper a hierarquia da cena.

### As 4 Regras de Ouro do Repositório:
1. **Nunca commitar direto na branch `main`:**
   Toda nova tarefa deve ser desenvolvida em uma branch própria, nomeada com clareza:
   ```bash
   git checkout main
   git pull origin main
   git checkout -b feature/nome-da-sua-tarefa
   ```
2. **Divisão Estrita por Arquivo (Arquitetura de Sub-cenas):**
   - **Nunca edite a cena raiz de outro colega.** Se você precisa criar uma mecânica nova (ex: minigame, livro de visitas, novo NPC, novo quebra-cabeça), crie uma **cena isolada** dentro de `cenas/` (ex: `cenas/MinigameJangada.tscn`) e seu script correspondente em `scripts/` (ex: `scripts/MinigameJangada.gd`).
   - Apenas o responsável pela cena integradora instanciará a sub-cena final na fase correspondente.
3. **Rotina Obrigatória de Sincronização Diária:**
   - **Antes de começar o dia de trabalho:**
     ```bash
     git checkout main
     git pull origin main
     git checkout feature/nome-da-sua-tarefa
     git merge main
     ```
   - **Ao concluir e testar sua tarefa:**
     ```bash
     git status
     git add .
     git commit -m "feat: implementa sua tarefa detalhada"
     git push origin feature/nome-da-sua-tarefa
     ```
   - Abra um **Pull Request (PR)** no GitHub e solicite a revisão de outro membro da equipe antes do merge na `main`.
4. **Padronização de Assets:**
   - Ao importar novas imagens, recorte-as previamente com fundo transparente (PNG) e salve em subpastas organizadas dentro de `assets/`.
   - Nunca importe folhas compostas sem fatiar para usar como fundo de cenas.

---

## 3. 🚨 Revisão de Problemas Críticos & Diagnósticos

A equipe identificou e mapeou três áreas que exigiam correção estrutural:

### 1. Colisão dos NPCs Figurantes no Museu (Empurrão Contínuo) — [EM ANDAMENTO]
- **Diagnóstico:** Quando o jogador colide com os estudantes figurantes que caminham pelo salão do Museu, o jogador empurra os NPCs continuamente pelo chão sem resistência física.
- **Causa:** Camadas de física (`collision_layer` e `collision_mask`) e tratamento no `move_and_slide()` de [`scripts/EstudanteFigurante.gd`](file:///home/antigravity/LaraSLGomes/viagemATerraDaLuz-Game/scripts/EstudanteFigurante.gd).
- **Ação:** Configurar o NPC como corpo cinemático com detecção de desvio/parada para que ele pare e cumprimente o jogador ou desvie suavemente em vez de ser arrastado.

### 2. Elementos Fora de Enquadro e Sem Sentido Composicional — [RESOLVIDO NA FASE 1 / EM ANDAMENTO NO MUSEU]
- **Diagnóstico:** Sprites multi-elementos não recortados estavam gerando distorções de escala, repetições desalinhadas e caixas pretas na visualização das fases.
- **Solução Padronizada:** Todos os elementos visuais devem ser fatiados em PNGs modulares transparentes e alinhados individualmente no Godot com posições (`position`), escalas (`scale`) e ordens de renderização (`z_index`) coerentes.

### 3. Revisão Conceitual e Visual da Fase 1 ("Jangadas e Liberdade") — [✅ CONCLUÍDO]
- **Diagnóstico:** A disposição original da praia e do mar na Fase 1 utilizava uma imagem composta com barras pretas esticada de maneira plana, com plataformas de `ColorRect` marrom genéricas e sem sensação de profundidade de um porto histórico de 1884.
- **Implementação Realizada:**
  1. Criação do nó `ParallaxBackground` com camadas de Céu/Sol de Fortaleza, Horizonte Oceânico e Ondas Animadas contínuas.
  2. Implementação do Plano Médio com a Faixa de Areia da Praia do Peixe e Cais de Embarque (trapiche) montado inteiramente com módulos recortados de madeira e estacas.
  3. Adição de jangadas costeiras aportadas, barricadas de café e barris alfandegários contextualizados com a abolição cearense.
  4. Articulação com o singleton [`scripts/global.gd`](file:///home/antigravity/LaraSLGomes/viagemATerraDaLuz-Game/scripts/global.gd) para salvar o retorno triunfal no quadro do Museu da UNIFOR.

---

## 4. 🗺️ Desenvolvimento das Outras Fases Históricas (Fases 2, 3 e 4)

O jogo abrange a jornada completa da identidade histórica do Ceará através dos 4 quadros do Museu. Cada fase deve ser criada como uma cena própria em sua branch correspondente:

| Fase | Tema Histórico | Quadro Conector no Museu | Ideia de Cenário & Mecânica |
|---|---|---|---|
| **Fase 1** | **Jangadas e Liberdade (1884)** • Abolição e Dragão do Mar | *Arrasto das Jangadas* | Praia do Peixe, cais de madeira, entrega do manifesto abolicionista e minigame com jangadas. |
| **Fase 2** | **A Grande Seca & Resistência (1877)** • Memória Sertaneja | *Vozes da Caatinga* | Sertão com mandacarus e juazeiros, busca por poços d'água, solidariedade entre retirantes e resgate cultural de cordéis. |
| **Fase 3** | **Lendas do Alencar • Iracema** • Mito Fundador | *Lendas do Alencar* | Litoral com lagoas, dunas e carnaúbas, narrativa com os povos indígenas Tabajara/Pitiguara e elementos da obra de José de Alencar. |
| **Fase 4** | **Romeiros da Fé • Padre Cícero** • Cariri Místico | *Romeiros de Juazeiro* | Ruas históricas de Juazeiro do Norte do início do séc. XX, artesanato popular de palha e madeira, colina do Horto e cortejo dos fiéis. |

---

## 5. 🎬 Desfecho Final do Jogo: O Retorno e Saída dos Quadros

1. **Conclusão de Cada Fase e Retorno ao Museu:**
   - Ao ativar o portal no final de qualquer fase, a variável `Global.quadro_retorno_id` recebe o identificador do quadro correspondente (ex: `"jangadeiros"`).
   - Ao carregar o Museu (`scripts/museu_fase.gd`), o jogador é posicionado diante da moldura do quadro e desce suavemente com partículas e som temático de vitória.
2. **Grand Finale (Após Concluir os 4 Quadros):**
   - Ao retornar do quarto quadro concluído, ativa-se uma reunião geral com a Professora Sofia e todos os estudantes no salão central do museu.
   - Abertura automática do Álbum/Livro de Visitas com todos os registros e fotos históricas desbloqueadas, seguido pelos créditos da equipe.

---

## 6. 🎯 Tabela de Tarefas e Próximos Passos Atualizada

> 💡 **Para trabalhar em paralelo sem risco de conflito:** Cada integrante ou dupla deve escolher uma linha da tabela abaixo, criar a branch indicada e atuar **exclusivamente** nos arquivos listados na coluna de foco.

| # | Área / Módulo | Tarefa Específica | Responsável Sugerido | Branch Git Dedicada | Arquivo(s) Exclusivo(s) de Foco | Critérios de Aceite |
|---|---|---|---|---|---|---|
| **T01** | **Física & NPCs** | Corrigir colisão dos figurantes para evitar empurrão passivo contínuo | Dev Física / Gameplay | `feature/colisao-figurantes-museu` | `cenas/EstudanteFigurante.tscn`<br>`scripts/EstudanteFigurante.gd` | Jogador não desloca o NPC ao andar contra ele; NPC para ou desvia educadamente. |
| **T02** | **Cenografia Museu** | Refinar proporções e alinhamento do salão e mobílias | Dev Cenografia / Arte | `feature/cenografia-alinhamento-museu` | `cenas/museu_fase.tscn` | Quadros e mobílias com alturas coerentes com a linha de visão do jogador. |
| **T03** | **Nova Fase 2** | Criar cenário e mecânica da Caatinga (A Grande Seca de 1877) | Dupla Dev 1 | `feature/fase-2-sertao-1877` | `cenas/fase_2.tscn`<br>`scripts/fase_2.gd`<br>`cenas/RetiranteNPC.tscn` | Cena jogável da Fase 2 com mandacarus, busca por água, diálogo com retirantes e portal de retorno. |
| **T04** | **Nova Fase 3** | Criar cenário e narrativa de Iracema (Litoral & Alencar) | Dupla Dev 2 | `feature/fase-3-lendas-alencar` | `cenas/fase_3.tscn`<br>`scripts/fase_3.gd`<br>`cenas/IracemaNPC.tscn` | Dunas, lagoas, elementos da literatura alencarina e artefato de cordel histórico. |
| **T05** | **Nova Fase 4** | Criar cenário e cortejo de Juazeiro do Norte (Padre Cícero) | Dupla Dev 3 | `feature/fase-4-romeiros-juazeiro` | `cenas/fase_4.tscn`<br>`scripts/fase_4.gd`<br>`cenas/RomeiroNPC.tscn` | Ruas de Juazeiro do Norte, cortejo dos romeiros, artesanato de palha e estátua do Horto. |
| **T06** | **Minigame Fase 1** | Criar minigame modular da travessia de jangada no mar | Dev Gameplay | `feature/minigame-jangada-fase1` | `cenas/MinigameJangada.tscn`<br>`scripts/MinigameJangada.gd` | Sub-cena isolada em que o jogador navega a jangada desviando de recifes e navios negreiros. |
| **T07** | **Interface & Progresso** | Desenvolver Livro de Visitas / Álbum de Conquistas Históricas | Dev UI / Front | `feature/album-livro-visitas` | `cenas/LivroVisitas.tscn`<br>`scripts/LivroVisitas.gd` | Janela modal estilo álbum com carimbos dos 4 quadros e fichas históricas desbloqueadas. |
| **T08** | **Áudio & Sonoplastia** | Integrar efeitos sonoros de passos, água, praia e cliques | Dev Áudio / Som | `feature/sonoplastia-geral` | `audios/sfx/`<br>`cenas/options_menu.tscn` | Trilha sonora balanceada, sons de passos na areia/madeira e feedback de cliques limpos. |
| **T09** | **Grand Finale** | Implementar cutscene final com a Professora Sofia e turma | Dev Narrativa / Lógica | `feature/desfecho-final-jogo` | `cenas/CutsceneFinal.tscn`<br>`scripts/CutsceneFinal.gd` | Disparada após completar os 4 quadros, reunindo a turma com mensagem pedagógica e créditos. |

---

## 7. 🛠️ Como Iniciar Uma Tarefa Agora (Passo a Passo)

1. Faça o pull da versão atualizada da `main`:
   ```bash
   git checkout main
   git pull origin main
   ```
2. Crie sua branch a partir da tabela acima:
   ```bash
   git checkout -b feature/sua-tarefa
   ```
3. Abra o projeto no Godot 4.
4. Desenvolva sua sub-cena ou edite **apenas** os arquivos atribuídos à sua tarefa.
5. Teste a funcionalidade rodando a cena isolada (`F6` no Godot) antes de rodar o jogo completo (`F5`).
6. Suba suas alterações para o repositório e abra um Pull Request para revisão da equipe!
