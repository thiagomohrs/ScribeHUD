# 📜 ScribeHUD

**Overlay nativo para macOS (macOS 14+ / Apple Silicon & Intel) criado para Path of Exile 2 (versão 1.0).**

O **ScribeHUD** é um aplicativo leve de barra de menus (`MenuBarExtra`, sem ícone no Dock) com painel flutuante translúcido (`NSPanel`) que combina sua **Build ativa** com múltiplos **Guias Modulares** (Campanha, Bosses, Craft, Atlas e Liga) em tempo real — com navegação de mapas por *landmarks*, alertas de recompensas permanentes (`+ESPÍRITO`, `+2 PASSIVAS`, `+10% RES`) e importação direta de **Path of Building 2**, **Maxroll** e **Mobalytics**.

---

## 📸 Prévia da Interface

<table>
  <tr>
    <td align="center" width="50%">
      <img src="docs/screenshots/overlay-navigation.png" alt="Overlay com Navegação de Mapas e Recompensa Permanente" width="380" />
      <br />
      <sub><strong>Navegação de Mapas &amp; Recompensas Permanentes</strong> — Bloco de landmark (<code>+ESPÍRITO</code>), Dicas Gerais, Dica da sua Build e alerta Co-op.</sub>
    </td>
    <td align="center" width="50%">
      <img src="docs/screenshots/overlay-item-eval.png" alt="Overlay com Avaliação de Item e Marco de Ascendência" width="380" />
      <br />
      <sub><strong>Avaliação de Item (<code>⌥I</code>) &amp; Ascendência</strong> — Banner temporário com score contra <code>build_weights</code> + marco de gemas e alerta do 2º Teste.</sub>
    </td>
  </tr>
</table>

<p align="center">
  <img src="docs/screenshots/import-build-hub.png" alt="Hub Vincular / Importar Build" width="560" />
  <br />
  <sub><strong>Hub Vincular / Importar Build</strong> — Importação nativa de Path of Building 2 (Base64 + zlib + XML), URL Externa (Maxroll / Mobalytics) e Editor Rápido / JSON.</sub>
</p>

---

## ⚠️ Conformidade com os Termos de Serviço da GGG (Nov/2026)

A Grinding Gear Games estabelece explicitamente:

> *"Reading from the screen or clipboard may only be performed once per manual key press."*

O **ScribeHUD** foi projetado para respeitar 100% dessas regras:

- ✅ **`Client.txt` (Log Passivo):** Lê apenas novas linhas anexadas ao log oficial do jogo (`level_up` e `zone_enter`), com auto-detecção para cliente standalone e Steam.
- ✅ **Inspeção de Item (`Option + I`):** Lê o `NSPasteboard` **uma única vez** quando você pressiona `⌥I` (após copiar o item no jogo com `Cmd+C` / `Ctrl+C`). **Zero polling em segundo plano.**
- ✅ **OCR de Bancadas / Gemcutting (`Option + S`):** Captura **1 único frame** local via `ScreenCaptureKit` + `Apple Vision` apenas quando você pressiona `⌥S` (com cooldown de 30s). **Zero captura periódica automática.**
- ✅ **Modo Click-Through (`Option + G`):** O overlay ignora cliques por padrão (`ignoresMouseEvents = true`) e só aceita interação/arraste quando destravado via `⌥G`.
- 🚫 **Nunca faz:** Leitura de memória, injeção de código, automação de gameplay ou envio de inputs ao jogo.

---

## ✨ Recursos Principais

### 1. Arquitetura Modular: Builds + Múltiplos Guias Simultâneos
Todos os arquivos ficam em `~/Library/Application Support/ScribeHUD/`:
- **`Builds/` (`schema_type: "build"`):** Define `build_weights`, `vendor_regex`, `gem_progression` por nível e `situational_overrides` indexados por tags (`single_target`, `forgemaster_craft`, `gemcutting`, `town_vendor`, `coop_synergy`).
- **`Guides/` (`schema_type: "guide"`):** Guias independentes por categoria (`campaign`, `bosses`, `atlas`, `craft`, `league`) que podem ser ligados/desligados simultaneamente via checkboxes no menu.
- **Cruzamento em Tempo Real:** Ao entrar em uma zona, chefe ou bancada, o motor cruza os `context_tags` do guia com os `situational_overrides` da sua Build ativa e exibe separadamente **Dicas Gerais** e **Dica da sua Build**.

### 2. Navegação de Mapas (`NavigationHint`) & Recompensas Permanentes
- Bloco de alta visibilidade no topo do overlay com direção cardinal (`🧭 NE`, `🧭 Bordas Externas`, `🧭 Seguir Tochas & Pontes`) e pista visual de cenário (`landmark_tell`).
- Badges destacados para recompensas permanentes de campanha: **`+ESPÍRITO`** (Freythorn / Azak Bog), **`+2 PASSIVAS`** (Crowbell / Kabala / Deshar) e **`+10% RES`** (Beira / Sisters of Garukhan / Blackjaw), além de alertas **Co-op** (`coop_tip`) para chamar sua dupla antes de finalizar chefes opcionais.

### 3. Hub de Importação ("Vincular / Importar Build...")
Acessível diretamente pela barra de menus com 3 abas:
1. **Path of Building 2 (PoB2):** Cole o código Base64 do PoB2; o app descomprime `zlib` nativamente (`Compression`) e faz parse do XML (`<Build>`, `<Skill>`/`<Gem>`, `<Item>`).
2. **URL Externa (Maxroll / Mobalytics / Web):** Cole o link de um guia web para gerar um rascunho editável de `BuildProfile` e ativar o botão **Abrir Guia** no overlay.
3. **Editor Rápido / JSON:** Edite `vendor_regex`, `build_weights` e `situational_overrides` diretamente na interface.

### 4. Arquivos Embutidos de Fábrica
- `Sources/ScribeHUD/Resources/Builds/infernalist_army_1_0.json` — **Witch Infernalist — Exército Permanente (1.0)** (progressão 1–60, ordem de ascendência 1.0, `build_weights` e `situational_overrides`).
- `Sources/ScribeHUD/Resources/Guides/campaign_acts_1_6.json` — Rotas de campanha (Atos 1–6), landmarks, testes de ascendência e recompensas permanentes.
- `Sources/ScribeHUD/Resources/Guides/forgemaster_craft_1_0.json` — Dicas de craft e gemcutting via OCR (`Forgemaster's Bench`, `Gemcutting`, `Passive Skill Tree`).

---

## 🌍 Idiomas Suportados (Top 10 PoE 2)

Troque o idioma instantaneamente pelo menu **ScribeHUD → Idioma / Language** (sem reiniciar o app). A troca atualiza a interface, o reconhecimento OCR (`Apple Vision`) e o parser multilíngue de `Client.txt` / área de transferência:

| Idioma | Código | Interface | Log `Client.txt` & Clipboard | OCR (`Vision`) |
| :--- | :---: | :---: | :---: | :---: |
| 🇧🇷 **Português (Brasil)** | `pt-BR` | ✅ | ✅ | ✅ |
| 🇺🇸 **English** | `en` | ✅ | ✅ | ✅ |
| 🇪🇸 **Español** | `es` | ✅ | ✅ | ✅ |
| 🇩🇪 **Deutsch** | `de` | ✅ | ✅ | ✅ |
| 🇫🇷 **Français** | `fr` | ✅ | ✅ | ✅ |
| 🇷🇺 **Русский** | `ru` | ✅ | ✅ | ✅ |
| 🇰🇷 **한국어 (Coreano)** | `ko` | ✅ | ✅ | ✅ |
| 🇯🇵 **日本語 (Japonês)** | `ja` | ✅ | ✅ | ✅ |
| 🇨🇳 **简体中文 (Chinês Simplificado)** | `zh-Hans` | ✅ | ✅ | ✅ |
| 🇹🇭 **ไทย (Tailandês)** | `th` | ✅ | ✅ | ✅ |

---

## ⌨️ Atalhos Globais

| Atalho | Ação |
| :--- | :--- |
| **`Option + G`** | Alterna entre modo **Travado (Click-Through)** e **Interativo** (arrastar janela, marcar checklist, navegar passos) |
| **`Option + I`** | Inspeciona o item atualmente copiado (`Cmd + C` → `⌥I`) contra os `build_weights` da Build ativa (e registra o slot para auditoria pós-morte) |
| **`Option + S`** | Escaneia a tela/bancada/Death Recap/loja 1 vez via OCR local (`ScreenCaptureKit` + `Apple Vision`) |
| **`Option + R`** | Copia instantaneamente `vendor_regex` da Build ativa para colar na loja (`Cmd + V`) |
| **`Option + M`** | Alterna **Modo Compacto** (auto-ativado após 4s em arenas de chefe, mantendo as dicas do Boss sempre visíveis) |
| **`Option + L`** | Mostra/oculta o **Croqui Esquemático de Layout da Área** (desenho minimalista com entrada, saída, WP, chefe e recompensas) |

### 5. Recursos Avançados (Fase 3)
- **Análise Pós-Morte (`has been slain`):** Detecta mortes no `Client.txt`, audita automaticamente slots defasados/sem defesas (`EquippedGearTracker`) com botão **Trade 2** de 1 clique e permite usar `⌥S` no **Death Recap** para diagnosticar o tipo de dano fatal (Fogo, Gelo, Raio, Físico, Caos, DoT).
- **Trade 2 Integrado:** Submenu **Buscar Upgrade no Trade 2 →** por slot filtrando pelo nível atual e atributos da Build ativa.
- **Importação Direta de `pobb.in`:** Cole códigos Base64 ou links `https://pobb.in/<id>` direto na aba PoB2.
- **Auto-Ocultar por Foco (`Cmd + Tab`):** Oculta o overlay ao sair do PoE 2 e reexibe ao voltar (com opção **Sempre Visível** no menu).
- **Hot-Reload de JSON & Auto-Update:** Recarrega `Builds/` e `Guides/` automaticamente ao editar arquivos (debounce 300ms) e verifica novas releases no GitHub.

### 6. Evoluções da Fase 4
- **Regex Dinâmica de Vendedor por Nível (`⌥R`):** `BuildProfile.dynamic_vendor_regex` adapta automaticamente o filtro de loja conforme a faixa de nível (`1–15`, `16–35`, `36–55`, `56–100`).
- **Cronômetro de Sessão & Splits por Ato:** `SplitTimerManager` mede automaticamente o tempo de cada Ato (Atos 1–6 + Endgame) via `Client.txt`, exibe `Ato X • MM:SS | Total HH:MM:SS` no overlay e oferece a janela **Histórico de Splits**.
- **Perfis Multi-Personagem:** Detecta automaticamente mudanças de personagem no `Client.txt` (ou seleção manual no menu **Personagem Ativo**), alternando build vinculada, guias, progresso, equipamentos e splits.
- **Assistente de Primeiro Uso (Onboarding Wizard):** Fluxo guiado em 3 passos na primeira abertura (`Client.txt`, permissões/ToS e teste interativo de `⌥G`, `⌥R` e `⌥I`).
- **Exportação de Build & Progresso:** Copie um resumo completo em **Markdown** (pronto para Discord/Reddit/GitHub) ou exporte o pacote completo `.json` via menu.

### 7. Evoluções da Fase 5 (Campanha & Endgame PoE 2 1.0)
- **Croqui Esquemático de Layout da Área (`⌥L`):** `AreaLayoutView` (SwiftUI `Canvas`) desenha o padrão do mapa (`outer_ring`, `u_shape`, `diagonal_ne`, `river_follow`, `grid_city`, `corridor_boss`) com marcadores de Entrada, Saída, Waypoint, Boss e Recompensa, alternável via `⌥L` ou ícone de mapa no cabeçalho.
- **Card Visual de Waystone — Risco em Cores (`⌥I`):** Ao copiar uma **Waystone** (`Cmd+C` → `⌥I`), o `WaystoneInspector` + `WaystoneCardView` analisa Tier, raridade, Corrupted, bônus (IIR/Pack Size/Waystones) e separa os mods em **Evitar** (vermelho) e **Procurar** (verde) contra as `waystone_rules` da Build ativa, com selo **Seguro / Atenção / Perigoso**.
- **Aba Consolidada de Recompensas Permanentes:** Janela dedicada (**Recompensas Permanentes...** no menu) com todos os bônus permanentes dos Atos 1–6 (`+Espírito`, `+2 Passivas`, `+10% Resistências`), busca, checkboxes de conclusão, filtros (**Todas**, **Deveria ter pego**, **Ainda vou pegar**) e botão **Alfinete (Pin)** para fixar o passo diretamente no overlay.
- **Calculadora de Unções (Anoints / Distilled Emotions):** Janela dedicada (**Calculadora de Unções (Anoints)...** no menu) com abas **Por Nó Notável / Build** (destacando nós relevantes para sua Build ativa) e **Minhas Emoções** (informe suas *Distilled Emotions* e veja todas as receitas craftáveis em tempo real).

---

## 📦 Instalação (macOS)

1. Acesse a aba **[Releases](https://github.com/thiagomohrs/ScribeHUD/releases)** e baixe o arquivo `ScribeHUD-<versão>-macOS.dmg` (opcionalmente valide a integridade com `shasum -a 256 -c ScribeHUD-<versão>-macOS.dmg.sha256`).
2. Abra o `.dmg` e arraste **`ScribeHUD.app`** para a pasta **Aplicativos** (`/Applications`).
3. **Primeira abertura (Gatekeeper em builds ad-hoc):** caso o macOS exiba aviso de desenvolvedor não identificado, clique com o botão direito → **Abrir**, ou remova o atributo de quarentena no Terminal:
   ```bash
   xattr -cr /Applications/ScribeHUD.app
   ```
4. **Permissão de Gravação de Tela (opcional, apenas para OCR `⌥S`):** em *Ajustes do Sistema → Privacidade e Segurança → Gravação de Tela e Áudio do Sistema*, habilite o **ScribeHUD**.

---

## 🛠️ Build Local

Requisitos: **macOS 14+** e **Xcode 15+ / Swift 5.9+**.

```bash
# Compilar e rodar testes unitários
swift build
swift test

# Executar em modo desenvolvimento
swift run ScribeHUD

# Gerar ícone (.icns), bundle universal .app, instalador .dmg e checksum SHA-256
./Scripts/build_release.sh 1.0.0
open dist/ScribeHUD.app
```

> Para assinatura oficial com Apple Developer ID, exporte `DEVELOPER_ID="Developer ID Application: Seu Nome (TEAMID)"` antes de rodar `./Scripts/build_release.sh`. Tags no formato `v*` (ex: `v1.0.0`) disparam automaticamente o workflow [.github/workflows/release.yml](.github/workflows/release.yml) no GitHub Actions.

---

## 📁 Estrutura do Projeto

```text
ScribeHUD/
├── Package.swift
├── README.md
├── .github/workflows/release.yml
├── Guides/
│   ├── README.md
│   └── guide_template.json
├── CommunityGuides/
├── Resources/
│   └── AppIcon.icns
├── Scripts/
│   ├── generate_icon.swift
│   ├── build_app.sh
│   └── build_release.sh
├── Sources/ScribeHUD/
│   ├── App/ (ScribeHUDApp.swift, Info.plist)
│   ├── Engine/ (GuideEngine.swift)
│   ├── Models/ (GuideModels.swift)
│   ├── Services/ (LogWatcher.swift, ItemInspector.swift, ScreenScanner.swift, BuildImporter.swift)
│   ├── UI/ (OverlayWindowController.swift, OverlayView.swift, ImportBuildView.swift)
│   └── Resources/
│       ├── Builds/infernalist_army_1_0.json
│       └── Guides/{campaign_acts_1_6.json, forgemaster_craft_1_0.json}
└── Tests/ScribeHUDTests/ScribeHUDTests.swift
```

---

## 🤝 Criando e Compartilhando Guias

Consulte [Guides/README.md](Guides/README.md) e o modelo oficial [Guides/guide_template.json](Guides/guide_template.json) para criar novos guias ou enviar Pull Requests na pasta `CommunityGuides/`.
