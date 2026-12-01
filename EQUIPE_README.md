# Viagem à Terra da Luz — Guia da Equipe (Status Atual na `main`)

> **Alinhado 100% ao `STORYTELLING.pdf` oficial.**  
> **Ótima notícia para a equipe:** O ciclo completo do jogo — **Menus, Save em JSON, Mochila/Diário (`F`), Hub do Museu, todas as 3 Fases Principais, os 2 Mini-games (Iracema e Fuga dos OVNIs em Quixadá) e a Cena Final com Créditos** — **já está jogável e conectado na `main`!**  
> Agora cada membro pode pegar sua fase/área para **polir arte, gameplay, áudio e diálogos até 100%**, sem bloquear ninguém!

---

## 1. Mapa do Jogo Atual (100% Conectado na `main`)

| Experiência | Origem no Museu | Cena (`.tscn`) | Script | ID Global (`fases_concluidas`) | Retorno (`quadro_retorno_id`) | Status na `main` |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **Menu & Save** | Início / Pausa (`ESC`) | `cenas/title_screen.tscn` / `options_menu.tscn` / `jogos_salvos.tscn` | `scripts/SaveManager.gd` | — | — | **Pronto** (3 slots JSON reais) |
| **Mochila & Diário** | Tecla **`F`** em qualquer fase | `cenas/MochilaUI.tscn` | `scripts/InventoryManager.gd` / `MochilaUI.gd` | — | — | **Pronto** (mouse + teclado + caderno paginado) |
| **Hub do Museu** | Central do jogo | `cenas/museu_fase.tscn` | `scripts/museu_fase.gd` | `"museu"` | — | **Pronto** (portais sequenciais, alunos falantes, Prof. Sofia, cena final) |
| **Fase 1: Dragão do Mar (1884)** | Quadro-Portal #1 (`Quadro1_DragaoDoMar`) | `cenas/fase_1.tscn` | `scripts/fase_1.gd` | `"fase_1"` | `"jangadeiros"` | **Pronta** (camadas limpas, 3 fragmentos com `E`, retorno suave) |
| **Fase 2: Cariri / Lampião (1924)** | Quadro-Portal #2 (`Quadro5_CaririLampiao`) | `cenas/fase_2_cariri.tscn` | `scripts/fase_2_cariri.gd` | `"fase_2_cariri"` | `"cariri_lampiao"` | **Base jogável na `main`** (pronta para polimento) |
| **Fase 3: Segredo do Patu (1932)** | Quadro-Portal #3 (`Quadro6_SegredoPatu`) | `cenas/fase_3_patu.tscn` | `scripts/fase_3_patu.gd` | `"fase_3_patu"` | `"seca_patu_1932"` | **Base jogável na `main`** (pronta para polimento) |
| **Mini-game 1: A Lenda de Iracema** | **Pedestal do Livro Raro** (`Pedestal_Iracema`) | `cenas/fase_4_iracema.tscn` | `scripts/fase_4_iracema.gd` | `"fase_4_iracema"` | `"iracema"` | **Base jogável na `main`** (pronta para polimento) |
| **Mini-game 2: Luzes de Quixadá (Fuga dos OVNIs)** | **Vitrine dos Monólitos** (`Vitrine_Quixada`) | `cenas/sidequest_quixada.tscn` | `scripts/sidequest_quixada.gd` + `OvniPatrulha.gd` | `"sidequest_quixada"` | `"quixada_luzes"` | **Base jogável na `main`** (fugir dos feixes dos OVNIs + 3 fragmentos) |
| **Cena Final & Créditos** | Automático no Museu após 3/3 quadros principais | `cenas/museu_fase.tscn` → `cenas/tela_encerramento.tscn` | `scripts/museu_fase.gd` / `tela_encerramento.gd` | — | — | **Pronta** (quadros brilham, turma se reúne, discurso com Diário e créditos) |

---

## 2. O Que Cada Membro Pode Assumir Agora (Sem Conflito de Git!)

Como todas as cenas já existem e se conectam ao Museu, **cada integrante pode escolher uma frente em sua própria branch** para elevar a qualidade para 100%:

1. **Polimento da Fase 2 — Cariri / Lampião (`cenas/fase_2_cariri.tscn` e `scripts/fase_2_cariri.gd`)**
   - Melhorar cenário da Chapada do Araripe (sprites de maior detalhe, cactos, cavernas, acampamento).
   - Enriquecer diálogos com o olheiro/cangaceiros e calibrar a dificuldade da patrulha da Polícia Volante (`PatrulhaTopDown`).
   - Adicionar áudio ambiente e música temática do sertão.

2. **Polimento da Fase 3 — O Segredo do Patu (`cenas/fase_3_patu.tscn` e `scripts/fase_3_patu.gd`)**
   - Aprofundar a ambientação dos casarões ingleses de pedra, trilhos de trem e abrigos dos retirantes de 1932.
   - Polir falas emocionantes dos retirantes e ajustar o ritmo das rondas dos guardas.
   - Adicionar trilha dramática e efeitos sonoros de vento seco / trem ao longe.

3. **Polimento do Mini-game 1 — A Lenda de Iracema (`cenas/fase_4_iracema.tscn` e `scripts/fase_4_iracema.gd`)**
   - Enriquecer o visual da mata cearense, lagoa e clareira da Jurema (ou transformar em puzzle literário ainda mais dinâmico!).
   - Polir as falas poéticas de Martim e Iracema baseadas em José de Alencar.

4. **Polimento do Mini-game 2 — Luzes de Quixadá / Fuga dos OVNIs (`cenas/sidequest_quixada.tscn`, `scripts/sidequest_quixada.gd`, `scripts/OvniPatrulha.gd`)**
   - Aprimorar o visual dos OVNIs, adicionar efeito sonoro de feixe/disco voador, variações de velocidade ou pedras de abrigo onde o feixe não alcança.
   - Ajustar o equilíbrio dos 3 escudos e checkpoints para ficar super divertido.

5. **Arte, Personalização e QA Final**
   - Melhorias visuais na tela de Personalização de Personagem (`cenas/personagens.tscn`).
   - Revisão de áudios (músicas exclusivas por fase + SFX) e testes completos de Save/Load (`user://save_slot_1..3.json`), Mochila (`F`) e Cena Final.

---

## 3. Controles Padronizados do Jogo

- **Mover:** `W A S D` ou Setas
- **Pular (cenas side-scroll):** `Espaço`
- **Interagir / Coletar / Entrar nos Portais e Puzzles:** **`E`** (ação `interagir`)
- **Abrir / Fechar Mochila e Diário:** **`F`** (ação `abrir_mochila`) — navegação por Mouse e Teclado (`WASD`/Setas + `Enter`)
- **Pausa / Configurações / Salvar Jogo:** **`ESC`**

---

## 4. Regras de Ouro para Trabalhar em Equipe no Git + Godot

1. **Sempre comece atualizando a `main` e criando sua branch:**
   ```bash
   git checkout main
   git pull origin main
   git checkout -b feat/polimento-fase-2
   ```
2. **Recarregue o projeto no Godot após `git pull`:** Se o Godot já estiver aberto, use **Projeto → Recarregar Projeto Atual** para reconhecer novos Autoloads, texturas e ações de teclado.
3. **Nunca duplique scripts com `class_name` na raiz do repositório:** Todos os scripts novos devem ficar exclusivamente dentro de `scripts/` (evita erro de `Parser Error: hides a global script class`).
4. **Não altere os IDs de fase nem os caminhos `.tscn` da tabela acima** sem avisar a equipe — o Hub do Museu, o `SaveManager`, o `InventoryManager` (Diário) e a Cena Final usam exatamente esses IDs para funcionar automaticamente!
