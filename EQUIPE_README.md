# 🚀 Guia de Desenvolvimento Colaborativo & Status do Projeto
**Viagem à Terra da Luz (Godot 4)**

---

## 1. 📋 O que Já Foi Feito

### 👤 Sistema de Personagem & Customização
- **Spritesheets 4x3:** Substituição dos moldes legados e matrizes 6x6 por matrizes padronizadas 4 colunas × 3 linhas (Baixo, Cima, Direita), com `flip_h` no script para esquerda.
- **Palette Swap Shaders:** Customização de tons de pele (Clara, Média, Escura/Negra) e camisa (Vermelha, Azul, Verde, Amarela).
- **5 Cortes de Cabelo por Gênero:** Cabelos estilizados em spritesheets próprios acompanhando a matriz 4x3.
- **Persistência Global:** [`Global.gd`](scripts/Global.gd) preservando todas as escolhas entre cenas.

### 🏛️ Museu da UNIFOR (Área Hub)
- **Cenário Amplo (~5500px):** Galeria ampla com iluminação de spots, CanvasModulate e poeira suspensa.
- **Quadros Históricos Interativos:** Componente modular [`QuadroHistorico.tscn`](cenas/QuadroHistorico.tscn) com balão de interação e modal em tela cheia com arte em Alta Definição (HD) e ficha técnica de 4 obras cearenses.
- **Mobiliário Modular Integrado:** Bancos, vitrines históricas, pedestais com estátuas e placas de ala recortados de `assets/Museu Sprites/`.
- **NPCs Visitantes (Estudantes):** Figurantes andando de forma autônoma pelo salão com variações de cabelo, pele e gênero.
- **Portal Histórico:** Efeito luminoso e portal no quadro dos jangadeiros que leva à Fase 1.

### 🌊 Fase 1: "Jangadas e Liberdade • 1884 - Dragão do Mar"
- **Cenário Histórico da Praia do Peixe:** Areia, estrada de terra, ondas do mar animadas e atmosfera litorânea.
- **NPC Histórico:** Dragão do Mar com diálogo explicativo sobre a recusa em transportar escravizados no Ceará.
- **Mecânica de Coleta:** Colecionáveis de documentos históricos com interface de contagem.

---

## 2. 👥 Como Trabalhar em Equipe Sem Conflito no Git (Godot 4)

> ⚠️ **Atenção:** No Godot, os arquivos `.tscn` (cenas) são arquivos de texto estruturados. Se duas pessoas editarem a mesma cena ao mesmo tempo na mesma branch, haverá conflito de merge de IDs que pode corromper a cena.

### As 3 Regras de Ouro:
1. **Nunca commitar direto na `main`:**
   Toda nova tarefa deve ser feita em uma branch própria:
   ```bash
   git checkout -b feature/nome-da-tarefa
   ```
2. **Divisão Modular por Arquivo:**
   - Quem mexe em **Lógica/Fase 1** mexe em `cenas/fase_1.tscn` e `scripts/fase_1.gd`.
   - Quem mexe em **Arte/Museu** mexe em sub-cenas dedicadas.
   - Sempre que possível, converta elementos em **sub-cenas instanciadas** (ex: criar uma cena para cada minigame ou NPC), para que ninguém edite a mesma cena raiz ao mesmo tempo.
3. **Rotina de Sincronização:**
   - **Antes de começar:** `git checkout main` -> `git pull origin main` -> `git checkout sua-branch` -> `git merge main`.
   - **Ao terminar:** `git push origin sua-branch` e abra um Pull Request (PR) para revisão e merge no GitHub.

---

## 3. 🚨 Problemas Críticos & Bugs Identificados (Atenção Imediata da Equipe!)

A equipe deve priorizar a resolução dos seguintes pontos observados em jogo:

1. **Bug de Colisão dos NPCs Figurantes no Museu (Empurrão Contínuo):**
   - **Problema:** Quando o jogador colide ou esbarra em outro personagem (estudante figurante), o jogador vai empurrando o NPC continuamente pelo cenário enquanto anda.
   - **Solução recomendada:**
     - Revisar o `collision_layer` e `collision_mask` em [`cenas/EstudanteFigurante.tscn`](file:///home/antigravity/LaraSLGomes/viagemATerraDaLuz-Game/cenas/EstudanteFigurante.tscn).
     - No script [`scripts/EstudanteFigurante.gd`](file:///home/antigravity/LaraSLGomes/viagemATerraDaLuz-Game/scripts/EstudanteFigurante.gd), configurar para que o NPC não receba impulso do jogador, ou adicionar comportamento de desvio/parada para não ser deslocado passivamente.

2. **Elementos Fora de Enquadro e Sem Sentido Composicional (Museu e Fase 1):**
   - **Problema:** Proporções, alinhamentos, alturas e disposição dos elementos estão desregulados em ambas as fases.
   - **Causa Raiz nos Assets:** As imagens fornecidas contêm uma coleção inteira de objetos agrupados em um único arquivo grande.
   - **Instrução mandatória:**
     - **Não aplicar imagens compostas diretamente como fundo/textura de nós grandes.**
     - Devem fatiar/recortar individualmente cada componente visual (cada banco, coluna, parte de praia, jangada, onda, placa) em arquivos PNG individuais com canal alfa (fundo transparente).
     - Montar as cenas no editor 2D do Godot como elementos modulares independentes (`Sprite2D` com escalas, posições e `z_index` ordenados coerentemente).

3. **Revisão Conceitual da Fase 1 ("Jangadas e Liberdade"):**
   - **Problema:** A disposição atual da praia/mar não faz sentido com a narrativa histórica de 1884.
   - **Solução recomendada:** Reestruturar as camadas de fundo (Parallax com céu e mar ao longe), plano médio (faixa de areia e ancoradouro das jangadas) e primeiro plano (personagens e itens) com recortes modulares adequados.

---

## 4. 🗺️ Desenvolvimento das Outras Fases Históricas (Fases 2, 3 e 4)

O jogo **não se resume à Fase 1**. Existem outros 3 quadros históricos no Museu que devem possuir seus próprios portais e fases jogáveis completas:

| Fase | Tema Histórico | Quadro Conector no Museu | Ideia de Gameplay / Cenário |
|---|---|---|---|
| **Fase 1** | **Jangadas e Liberdade (1884)** • Abolição e Dragão do Mar | *Arrasto das Jangadas* | Praia do Peixe, entrega do manifesto abolicionista e minigame com a jangada no mar. |
| **Fase 2** | **A Grande Seca & Resistência (1877)** • Memória Sertaneja | *Vozes da Caatinga* | Sertão cearense com mandacarus, busca por água, solidariedade entre retirantes e resgate cultural de cordéis. |
| **Fase 3** | **Lendas do Alencar • Iracema** • Mito Fundador | *Lendas do Alencar* | Litoral com lagoas e dunas, interação com o universo indígena Tabajara/Pitiguara e literatura romântica. |
| **Fase 4** | **Romeiros da Fé • Padre Cícero** • Cariri Místico | *Romeiros de Juazeiro* | Ruas de Juazeiro do Norte do início do séc. XX, artesanato popular, colina do Horto e cortejo dos romeiros. |

> **Orientação para a equipe:**  
> Como as outras fases ainda precisam ser criadas do zero (`fase_2.tscn`, `fase_3.tscn`, `fase_4.tscn`), **essa é a melhor oportunidade para trabalhar em paralelo sem risco de conflito de Git**:
> - Cada integrante ou dupla pode assumir **uma fase inteira diferente** em sua própria branch (`feature/fase-2-seca`, `feature/fase-3-iracema`, etc.).
> - Criem a cena da fase dentro de `cenas/` com seu script em `scripts/` e conectem o portal correspondente no quadro do Museu.

---

## 5. 🎬 Desfecho Final do Jogo: O Retorno e Saída dos Quadros

Uma mecânica e momento narrativo crucial para a conclusão da experiência do jogador:

### O Fluxo de Saída / Conclusão:
1. **Conclusão de Cada Fase (Retorno ao Museu):**
   - Ao cumprir o objetivo histórico da fase (ex: entregar os manifestos ao Dragão do Mar na Fase 1, encontrar água/resistência na Fase 2, etc.), surge um feixe de luz ou vórtice temporal comemorativo.
   - O jogador interage com o vórtice e uma transição suave de fade-to-white o transporta de volta para o salão do Museu.
   - **Animação de Saída do Quadro:** No Museu, o personagem "cai" ou "sai caminhando" de dentro da moldura do quadro correspondente, aterrissando no chão do museu enquanto partículas douradas se dissipam.
   - Um som de vitória toca e um **Selo Histórico / Registro** é carimbado no Livro de Visitas do aluno.

2. **Cena Final do Jogo (Grand Finale):**
   - Após visitar todos os quadros (ou concluir a jornada completa), o personagem emerge do último quadro diretamente na frente da **Professora Sofia** e de todos os estudantes da turma reunidos em semicírculo.
   - **Diálogo de Encerramento:** A professora elogia a compreensão do aluno sobre a verdadeira riqueza da história cearense ("A Terra da Luz").
   - **Créditos e Livro Completo:** Exibição do Livro de Visitas aberto com todas as ilustrações e fotos históricas desbloqueadas, seguido pelos créditos da equipe e botão para retornar ao Menu Inicial.

> **Instrução técnica para implementação da saída do quadro:**
> - Criar uma flag no singleton [`Global.gd`](file:///home/antigravity/LaraSLGomes/viagemATerraDaLuz-Game/scripts/Global.gd), ex: `Global.quadro_retorno_id = "jangadeiros"`.
> - Quando o Museu carregar (`_ready`), se houver um `quadro_retorno_id`, posicionar o jogador na coordenada exata daquele quadro (`position = quadro.position`), tocando uma animação via `Tween` dele descendo suavemente da moldura com `modulate.a` de 0.0 para 1.0 e emitindo partículas de teletransporte.

---

## 6. 🎯 Próximos Passos (Divisão de Tarefas Sugerida)

| Área | Tarefa | Arquivos de Foco |
|---|---|---|
| **Física & Colisão (Museu)** | Corrigir colisão dos figurantes para evitar empurrão infinito | `cenas/EstudanteFigurante.tscn`, `scripts/EstudanteFigurante.gd` |
| **Recorte & Fatiamento de Assets** | Fatiar imagens multi-elementos em PNGs individuais transparentes | `assets/Museu Sprites/` e assets das Fases |
| **Cenografia & Enquadro (Fase 1)** | Reestruturar a praia/porto histórico com camadas modulares e coerentes | `cenas/fase_1.tscn`, `scripts/fase_1.gd` |
| **Cenografia & Enquadro (Museu)** | Ajustar alturas, proporções e alinhamento dos quadros e mobílias | `cenas/museu_fase.tscn` |
| **Nova Fase 2 (Sertão 1877)** | Criar cenário da caatinga, NPC sertanejo e desafio da seca | `cenas/fase_2.tscn`, `scripts/fase_2.gd` |
| **Nova Fase 3 (Iracema)** | Criar cenário das dunas/lagoas e narrativa de Alencar | `cenas/fase_3.tscn`, `scripts/fase_3.gd` |
| **Nova Fase 4 (Padre Cícero)** | Criar cenário do Cariri/Juazeiro e cortejo dos romeiros | `cenas/fase_4.tscn`, `scripts/fase_4.gd` |
| **Desfecho & Saída dos Quadros** | Implementar animação/lógica do retorno saindo da moldura e cutscene final | `scripts/museu_fase.gd`, `scripts/Global.gd` |
| **Fase 1 (Gameplay)** | Minigame da travessia de jangada ou entrega de manifesto | `cenas/fase_1.tscn` |
| **Museu (Interface)** | Livro de Visitas / Álbum de Conquistas das Fases | `cenas/museu_fase.tscn` |
| **Sonoplastia & UI** | Sons de passos, clique de botões e trilhas regionais | `audios/`, `cenas/options_menu.tscn` |
