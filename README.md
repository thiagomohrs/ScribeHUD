# 📜 ScribeHUD

**Overlay nativo, minimalista e 100% passivo para macOS (macOS 14+ / Apple Silicon & Intel) criado para Path of Exile 2 (1.0).**

O **ScribeHUD** aparece na **Dock** e na barra de menus (`MenuBarExtra`, com opção de ocultar da Dock em **⚙️ → Mostrar na Dock**) com um painel flutuante translúcido (`NSPanel`), movível e redimensionável, que combina **1 Build ativa** com **múltiplos Guias Modulares** (Campanha, Bosses, Craft, Atlas e Liga) em tempo real — oferecendo navegação por *landmarks*, croqui esquemático de mapas (`⌥L`), avaliação visual de **Waystones** e **Itens** (`⌥I`), rastreador de **Recompensas Permanentes**, **Calculadora de Unções (Anoints)**, cronômetro de **Splits por Ato** e importação direta de **Path of Building 2 / `pobb.in` / Maxroll / Mobalytics**.

---

## 📸 Prévia da Interface

### Overlay em Jogo (Campanha, Endgame & Avaliação sob Demanda)

<table>
  <tr>
    <td align="center" width="50%">
      <img src="docs/screenshots/overlay-navigation.png" alt="Overlay com Navegação de Mapas e Croqui Esquemático (⌥L)" width="380" />
      <br />
      <sub><strong>Navegação &amp; Croqui da Área (<code>⌥L</code>)</strong> — Cabeçalho unificado (Nível, Zona, Ato/Tempo), bloco de landmark (<code>+ESPÍRITO</code>), desenho esquemático do mapa, Dicas Gerais, Dica da sua Build e alerta Co-op.</sub>
    </td>
    <td align="center" width="50%">
      <img src="docs/screenshots/overlay-waystone.png" alt="Overlay com Card Visual de Waystone — Risco em Cores (⌥I)" width="380" />
      <br />
      <sub><strong>Waystone Risk Card (<code>⌥I</code>)</strong> — Detecta Tier, raridade, <code>Corrupted</code>, bônus (IIR/Pack/Waystones) e separa mods em <strong>Evitar</strong> (vermelho) e <strong>Procurar</strong> (verde) com selo <strong>Seguro / Atenção / Perigoso</strong>.</sub>
    </td>
  </tr>
  <tr>
    <td align="center" colspan="2">
      <img src="docs/screenshots/overlay-item-eval.png" alt="Overlay com Avaliação de Item (⌥I) e Marco de Ascendência" width="380" />
      <br />
      <sub><strong>Avaliação de Equipamento (<code>⌥I</code>) &amp; Ascendência</strong> — Score instantâneo contra os <code>build_weights</code> da sua Build ativa + marco de gemas e alerta dos Testes de Ascendência.</sub>
    </td>
  </tr>
</table>

### Ferramentas de Campanha, Endgame e Importação

<table>
  <tr>
    <td align="center" width="50%">
      <img src="docs/screenshots/permanent-rewards.png" alt="Janela de Recompensas Permanentes dos Atos 1 a 6" width="420" />
      <br />
      <sub><strong>Recompensas Permanentes (Atos 1–6)</strong> — Todos os bônus de <code>+Espírito</code>, <code>+2 Passivas</code> e <code>+10% Resistências</code> com filtros (<em>Todas</em>, <em>Deveria ter pego</em>, <em>Ainda vou pegar</em>), checklist e botão <strong>Alfinete (Pin)</strong> para fixar no overlay.</sub>
    </td>
    <td align="center" width="50%">
      <img src="docs/screenshots/anoint-calculator.png" alt="Calculadora de Unções (Anoints / Distilled Emotions)" width="420" />
      <br />
      <sub><strong>Calculadora de Unções (Anoints)</strong> — Busque nós notáveis relevantes para sua Build ou informe seu inventário de <em>Distilled Emotions</em> para ver instantaneamente o que pode craftar.</sub>
    </td>
  </tr>
  <tr>
    <td align="center" colspan="2">
      <img src="docs/screenshots/import-build-hub.png" alt="Hub Vincular / Importar Build" width="540" />
      <br />
      <sub><strong>Hub Vincular / Importar Build</strong> — Importação nativa de Path of Building 2 (Base64 + zlib + XML / <code>pobb.in</code>), URL Externa (Maxroll / Mobalytics) e Editor Rápido / JSON.</sub>
    </td>
  </tr>
</table>

---

## ⚠️ Conformidade Estrita com os Termos de Serviço da GGG (Nov/2026)

A Grinding Gear Games estabelece explicitamente:

> *"Reading from the screen or clipboard may only be performed once per manual key press."*

O **ScribeHUD** respeita 100% dessas regras por arquitetura:

- ✅ **`Client.txt` (Log Passivo):** Lê apenas novas linhas anexadas ao log oficial do jogo (`level_up`, `zone_enter`, `has been slain` e troca de personagem), com auto-detecção para cliente standalone e Steam.
- ✅ **Inspeção de Item / Waystone (`Option + I`):** Lê o `NSPasteboard` **uma única vez** quando você pressiona `⌥I` (após copiar no jogo com `Cmd+C` / `Ctrl+C`). **Zero polling em segundo plano.**
- ✅ **OCR de Bancadas / Death Recap / Loja (`Option + S`):** Captura **1 único frame** local via `ScreenCaptureKit` + `Apple Vision` somente quando você pressiona `⌥S`. **Zero captura periódica automática.**
- ✅ **Modo Click-Through (`Option + G`):** Por padrão o overlay ignora cliques (`ignoresMouseEvents = true`) para nunca atrapalhar o combate; só aceita interação e arraste quando destravado via `⌥G`.
- 🚫 **Nunca faz:** Leitura de memória, injeção de código, automação de gameplay ou envio de inputs ao jogo.

---

## 🧭 Guia Prático de Utilização (Passo a Passo)

### 1. Primeira Configuração (Onboarding em 3 Passos)
1. Abra o **ScribeHUD.app** (ele aparece no ícone de pergaminho 📜 na barra de menus do macOS).
2. Na primeira execução, o **Assistente de Configuração** guia você automaticamente para:
   - Confirmar o caminho do `Client.txt` do Path of Exile 2 (auto-detectado ou selecionado manualmente).
   - Revisar a permissão opcional de Gravação de Tela (usada apenas quando você pressiona `⌥S`).
   - Testar os atalhos essenciais (`⌥G`, `⌥R`, `⌥I`) antes de entrar no jogo.
3. Posicione o overlay onde preferir: pressione **`⌥G`** para destravar, arraste o painel para o canto da tela e pressione **`⌥G`** novamente para voltar ao modo *Click-Through*.

### 2. Durante a Campanha (Atos 1 a 6)
- **Progressão automática:** Ao subir de nível ou mudar de área, o `Client.txt` atualiza o card ativo instantaneamente com **direção cardinal**, **pista visual (*landmark*)**, **dicas gerais** e **dicas específicas da sua Build**.
- **Croqui Esquemático da Área (`⌥L`):** Pressione **`⌥L`** (ou clique no ícone de mapa no cabeçalho quando interativo) para exibir o desenho minimalista da zona atual (`outer_ring`, `u_shape`, `diagonal_ne`, `river_follow`, `grid_city`, `corridor_boss`) mostrando Entrada, Saída, Waypoint, Chefe e Recompensa.
- **Recompensas Permanentes sem perder nada:** Abra **Recompensas Permanentes...** no menu da barra superior para ver todos os bônus de `+Espírito`, `+2 Passivas` e `+10% Resistências`. Use o filtro **Deveria ter pego** para descobrir o que ficou para trás e clique no **Alfinete (📌)** para fixar o card daquela zona direto no overlay.
- **Cronômetro & Splits por Ato:** O cabeçalho mostra `Ato X · MM:SS` em tempo real; consulte o comparativo completo em **Cronômetro & Splits → Histórico de Splits...**.
- **Modo Co-op:** Em chefes que dão bônus permanentes (Beira, Crowbell, King in the Mists, Kabala, Ignagduk, Blackjaw), um aviso destacado em ciano lembra você de chamar sua dupla antes de finalizar o chefe.

### 3. Nas Cidades, Lojas & Trade 2
- **Regex Dinâmica por Nível (`⌥R`):** Abra qualquer NPC vendedor no jogo, clique na barra de busca, pressione **`⌥R`** e depois **`Cmd + V`**. O ScribeHUD seleciona automaticamente a regex ideal para sua faixa de nível atual (ex: `Lv. 1–15`, `Lv. 16–35`, `Lv. 36–55`, `Lv. 56–100`).
- **Avaliação Instantânea de Itens (`Cmd + C` → `⌥I`):** Passe o mouse sobre um equipamento no jogo, pressione `Cmd + C` e em seguida **`⌥I`**. O overlay calcula o score com base nos `build_weights` da sua Build e registra o slot automaticamente para auditoria defensiva.
- **Buscar Upgrade no Trade 2:** No menu **Buscar Upgrade no Trade 2**, escolha qualquer slot (Cetro, Capacete, Peitoral, Botas, Anel, etc.) para abrir o site oficial do Trade 2 já pré-filtrado pelo seu nível atual e atributos prioritários da Build.

### 4. Em Chefes, Bancadas e Pós-Morte
- **Briefing Pré-Boss Automático (Troca de Itens/Armas Antes da Luta):** Ao entrar na zona que antecede um chefe (ex.: *Ogham Village* antes de *Count Geonor*, *Spires of Deshar / The Dreadnought* antes de *Jamanra*, *Jungle Ruins* antes da *Bog Witch*, *Aggorat / Utzaal* antes de *Doryani*), o overlay exibe automaticamente o bloco **PRÓXIMO CHEFE — PREPARE-SE** com:
  - 🛡️ **Dano do Boss** (qual resistência equipar em anéis/runas/charms),
  - 🚫 **Resistente a** (alerta se o chefe resiste ao seu elemento principal),
  - ⚡ **Fraco contra** (fraquezas para trocar arma/skill/suporte ofensivo),
  - 🔄 **Trocas sugeridas** (swaps rápidos de equipamento, arma, gema ou charm antes de puxar a luta) + botão **Ver Guia**.
- **Modo Compacto em Bosses (`⌥M`):** Ao entrar em arenas de chefe, o overlay alterna automaticamente após 4 segundos para o **Modo Compacto** (mantendo apenas o essencial da mecânica do chefe). Pressione **`⌥M`** para alternar manualmente quando quiser.
- **Análise Pós-Morte (`has been slain`):** Se o personagem morrer, o ScribeHUD exibe o card **Análise Pós-Morte** listando slots defasados/sem defesas com botão **Trade 2** de 1 clique. Abra a tela **Death Recap** do jogo e pressione **`⌥S`** para o OCR identificar o tipo de dano fatal (Fogo, Gelo, Raio, Físico, Caos ou DoT) e sugerir como mitigá-lo.
- **OCR de Bancadas & Gemcutting (`⌥S`):** Com a *Forgemaster's Bench* ou *Gemcutting* aberta, pressione **`⌥S`** para receber as prioridades de craft e gemas da sua Build.

### 5. No Endgame (Atlas / Waystones & Unções)
- **Card Visual de Waystone (`Cmd + C` → `⌥I`):** Copie qualquer Waystone no jogo e pressione **`⌥I`**. Em vez do banner genérico, o ScribeHUD exibe o **Waystone Risk Card** com Tier, status `Corrupted`, bônus (IIR / Pack Size / Waystone Drop), classificação de risco (**Seguro**, **Atenção** ou **Perigoso**) e duas colunas coloridas:
  - 🔴 **Evitar:** destaca mods letais configurados em `waystone_rules.avoid_mods` (ex: *Reflect*, *Cannot Leech*, *No Regeneration*, *Less Recovery Rate*, *Minus Maximum Resistances*).
  - 🟢 **Procurar:** destaca mods lucrativos de `waystone_rules.seek_mods` (ex: *Increased Item Rarity*, *Monster Pack Size*, *Rare Monsters*).
- **Calculadora de Unções (Anoints):** Abra **Calculadora de Unções (Anoints)...** no menu:
  - Aba **Por Nó Notável / Build:** pesquise nós ou ative o filtro *"Apenas relevantes para a Build ativa"* para ver a receita de 3 *Distilled Emotions* recomendada.
  - Aba **Minhas Emoções:** ajuste as quantidades das suas 10 *Distilled Emotions* (*Ire* até *Isolation*) para ver instantaneamente todas as unções craftáveis com o que você já tem no baú.

### 6. Importando Builds, Multi-Personagem e Exportação
- **Importar Build:** Clique em **Vincular / Importar Build...** e cole um código do **Path of Building 2**, link do **`pobb.in`**, URL do **Maxroll / Mobalytics** ou edite o JSON diretamente.
- **Perfis Multi-Personagem:** O ScribeHUD detecta automaticamente a troca de personagem no `Client.txt` (ou via menu **Personagem**) mantendo Build, guias, equipamentos, progresso e splits separados por personagem.
- **Exportar Resumo:** Em **Configurações & Arquivos**, copie um resumo formatado em **Markdown** (pronto para Discord/Reddit/GitHub) ou exporte o pacote completo `.json`.

---

## ⌨️ Referência Rápida de Atalhos Globais

| Atalho | Ação |
| :--- | :--- |
| **`Option + G`** | Alterna entre modo **Travado (Click-Through)** e **Interativo** (arrastar painel, abrir configurações ⚙️, marcar checklist, navegar cards) |
| **`Option + H`** | **Minimiza / Oculta ou Reexibe** o overlay instantaneamente (também disponível no botão `−` do cabeçalho) |
| **`Option + I`** | Inspeciona o item **ou Waystone** atualmente copiado (`Cmd + C` → `⌥I`) contra `build_weights` / `waystone_rules` |
| **`Option + L`** | Mostra/oculta o **Croqui Esquemático de Layout da Área** (`AreaLayoutView`) |
| **`Option + R`** | Copia a **Regex Dinâmica de Loja** correspondente à faixa de nível atual (`Cmd + V` no vendedor) |
| **`Option + S`** | Escaneia a tela/bancada/Death Recap/loja **1 única vez** via OCR local (`ScreenCaptureKit` + `Apple Vision`) |
| **`Option + M`** | Alterna **Modo Compacto** (auto-ativado em arenas de chefe) |

---

## ✨ Resumo Completo de Recursos

- **Arquitetura Modular (`Builds/` + `Guides/`):** Combine 1 Build ativa com múltiplos guias simultâneos (`campaign`, `bosses`, `atlas`, `craft`, `league`) com **Hot-Reload automático** ao editar arquivos JSON em `~/Library/Application Support/ScribeHUD/`.
- **Compatibilidade por Versão do Jogo (`supported_game_versions`):** Cada Build ou Guia pode declarar a lista de versões suportadas do PoE 2 (ex.: `["0.4", "0.5"]` ou `["1.0"]`). O ScribeHUD exibe a tag de versão no menu, permite escolher a versão ativa do jogo em **Configurações & Arquivos → Versão do Jogo** e alerta visualmente no overlay (`⚠️`) se algum guia/build ativo não for compatível com a versão atual.
- **Interface Simplificada & Auto-Ocultar por Foco:** Cabeçalho unificado sem poluição visual, barra de menus organizada em submenus lógicos e auto-ocultação inteligente ao dar `Cmd + Tab` para fora do PoE 2 (com opção *Sempre Visível*).
- **10 Idiomas Suportados (Top 10 PoE 2):** Troca instantânea pelo menu (sem reiniciar) atualizando UI, parser de `Client.txt`/clipboard e idiomas de OCR (`Apple Vision`): `pt-BR`, `en`, `es`, `de`, `fr`, `ru`, `ko`, `ja`, `zh-Hans` e `th`.
- **Conteúdo Embutido de Fábrica:**
  - `infernalist_army_1_0.json` — **Witch Infernalist — Exército Permanente (1.0)** (progressão 1–60, `dynamic_vendor_regex`, `waystone_rules`, `build_weights` e `situational_overrides`).
  - `campaign_acts_1_6.json` — Rotas dos Atos 1–6 com landmarks, `layout_pattern`/`layout_markers`, testes de ascendência e dicas co-op.
  - `forgemaster_craft_1_0.json` — Triggers de OCR para bancadas de craft e gemcutting.
  - `permanent_rewards_1_0.json` — Catálogo completo de recompensas permanentes (Atos 1–6).
  - `anoints_1_0.json` — Receitas de unções (*Distilled Emotions*) para Minions, Spirit, ES, Vida e Elemental.
- **Auto-Update Integrado:** Verifica novas versões direto no GitHub Releases com link para download do `.dmg`.

---

## 📦 Instalação (macOS)

### Opção 1: Download da Release (`.dmg`)
1. Acesse [**Releases**](https://github.com/thiagomohrs/ScribeHUD/releases) e baixe `ScribeHUD-<versão>-macOS.dmg`.
2. Arraste `ScribeHUD.app` para `/Applications`.
3. No primeiro uso, caso o Gatekeeper exiba aviso para app sem notarização Apple, clique com o botão direito → **Abrir** (ou execute `xattr -cr /Applications/ScribeHUD.app`).

### Opção 2: Compilar Localmente (Xcode / Swift 5.9+, macOS 14+)

```bash
git clone https://github.com/thiagomohrs/ScribeHUD.git
cd ScribeHUD

# Compilar e executar os testes unitários
swift build
swift test

# Gerar o app bundle + DMG de release em dist/
./Scripts/build_release.sh 1.0.0
```

> **Dica para desenvolvedores:** Para regenerar automaticamente todas as imagens em `docs/screenshots/`, execute:
> ```bash
> SCRIBEHUD_RENDER_SCREENSHOTS=1 swift test
> ```

---

## 🤝 Contribuindo com Guias da Comunidade

Quer compartilhar sua Build ou Guia modular com outros jogadores?

1. Confira o modelo em [`Guides/guide_template.json`](Guides/guide_template.json) e o guia de criação em [`Guides/README.md`](Guides/README.md).
2. Valide seu JSON no terminal com `jq . seu_guia.json`.
3. Faça um Fork, adicione seu arquivo em [`CommunityGuides/`](CommunityGuides/README.md) e abra um Pull Request seguindo o formato `[Guia 1.0] Classe Ascendência - Nome da Build`.

---

## 📁 Estrutura do Projeto

```text
ScribeHUD/
├── Package.swift
├── Sources/ScribeHUD/
│   ├── App/            # ScribeHUDApp.swift (MenuBarExtra enxuto), Info.plist
│   ├── Engine/         # GuideEngine.swift (composição Build × Guias, Waystones, Recompensas, Splits)
│   ├── Localization/   # Suporte a 10 idiomas (UI, log, clipboard e OCR)
│   ├── Models/         # GuideModels.swift, CharacterProfile.swift, Phase5Models.swift
│   ├── Services/       # LogWatcher, ItemInspector, WaystoneInspector, ScreenScanner,
│   │                   # BuildImporter, DeathAnalyzer, TradeLinkGenerator, SplitTimerManager,
│   │                   # AnointCalculator, ProgressExporter, DirectoryWatcher, UpdateChecker
│   ├── UI/             # OverlayView, OverlayWindowController, AreaLayoutView, WaystoneCardView,
│   │                   # PermanentRewardsView, AnointView, ImportBuildView, OnboardingView
│   └── Resources/      # Builds/, Guides/, permanent_rewards_1_0.json, anoints_1_0.json
├── Scripts/            # generate_icon.swift, build_app.sh, build_release.sh
├── Guides/             # Template e documentação de criação de guias
├── CommunityGuides/    # Espaço para PRs de guias da comunidade
├── docs/screenshots/   # Capturas de tela geradas automaticamente pela suíte de testes
└── Tests/              # ScribeHUDTests.swift (10 testes automatizados)
```

---

## 📄 Licença

Distribuído sob a licença MIT. Este projeto não é afiliado nem endossado pela Grinding Gear Games.
