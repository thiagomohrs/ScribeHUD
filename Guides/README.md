# Criando e Compartilhando Guias no ScribeHUD

O **ScribeHUD** usa arquivos `.json` simples e legíveis para disparar alertas em tempo real durante o jogo. Qualquer pessoa pode criar um guia do zero, importar uma build do Path of Building ou compartilhar arquivos com a comunidade.

---

## 2. Começando Rápido (usando `guide_template.json`)

1. **Copie** o arquivo `guide_template.json` da pasta de guias do ScribeHUD.
2. **Renomeie** para `<sua_build>.json` (ex: `pyromancer_ascendancy.json`).
3. **Edite** os campos obrigatórios:
   - `guide_id`: identificador único (ex: `poe2_1.0_pyromancer`).
   - `title`: título do guia (ex: "Pyromancer Ascendência - Build 1.0").
   - `author`: seu nome de usuário GitHub.
   - `game_version`: versão do jogo (ex: `"1.0.0"`).
4. **Configure** os `build_weights` com palavras-chave que você quer priorizar ao copiar modificadores de itens.
5. **Adicione** `triggers` com condições específicas para disparar dicas no jogo.
6. **Salve** o arquivo na pasta de guias.

Pronto! O guia estará disponível no menu do ScribeHUD sob o nome definido em `title`.

---

## 3. Estrutura do JSON (`guide_id`, `title`, `author`, `game_version`, `build_weights`, `triggers`)

```json
{
  "guide_id": "nome_unico_do_guia",
  "title": "Título do Guia (ex: 'Warlock Ascendência - Build 1.0')",
  "author": "SeuUsuarioGitHub",
  "game_version": "1.0.0",
  "build_weights": { ... },
  "triggers": [ ... ]
}
```

- **`guide_id`**: Identificador único, usado para referenciar o guia internamente. Sempre use versão (ex: `poe2_1.0_classe_ascendencia_build`).
- **`title`**: Título exibido no ScribeHUD e na lista de guias.
- **`author`**: Nome do autor (GitHub), usado para créditos e comunidade.
- **`game_version`**: Versão do jogo (ex: `"1.0.0"`), importante para validade e compatibilidade.
- **`build_weights`**: Dicionário com pesos de equipamento (ver seção 4).
- **`triggers`**: Lista de eventos que acionam dicas (ver seção 5).

---

## 4. Pesos de Equipamentos (`build_weights`) — explicando os dois formatos suportados

O campo `build_weights` aceita **dois formatos**:

### ✅ Formato 1: Lista ordenada (prioridade de palavras-chave)

```json
"sceptre": [
  "Level of all Minion Skills",
  "increased Spirit",
  "Minions deal",
  "Attack and Cast Speed"
]
```

- A ordem define a **prioridade de busca** ao copiar modificadores.
- O ScribeHUD procura cada palavra-chave em sequência. Se a primeira não for encontrada, passa para a próxima.
- Útil para priorizar **nível de habilidades**, **resistência** ou **dano elemental**.

### ✅ Formato 2: Mapa de pesos numéricos

```json
"sceptre": {
  "Level of all Minion Skills": 5,
  "increased Spirit": 3,
  "Minions deal": 4
}
```

- Atribui **peso numérico** para cada modificador.
- O ScribeHUD prioriza os itens com **maior peso**, ou seja, o que tem mais valor para sua build.
- Ideal quando você quer **priorizar certos atributos** (ex: dano > resistência) e não precisa de ordem fixa.

> ⚠️ **Importante**: O campo `_comment` é ignorado automaticamente pelo ScribeHUD. Use apenas para documentação.

---

## 5. Tipos de Triggers (`level_up`, `zone_enter`, `boss_encounter`, `screen_ocr`)

### 🎯 Tipo 1: `level_up`

Dispara ao chegar em um novo nível (ex: Nível 1 → 2).

```json
{
  "id": "lvl_1",
  "type": "level_up",
  "condition": { "level": 1 },
  "title": "Início da Campanha",
  "tips": [
    "Habilidade inicial recomendada e como linkar os primeiros suportes."
  ],
  "coop_tip": "Jogador 2 pode ajudar com a árvore passiva enquanto você escolhe."
}
```

> **`condition.level`**: Nível exato (1, 20, etc.) ou `>= 5`.

---

### 🏙️ Tipo 2: `zone_enter`

Dispara ao entrar em uma zona (ex: cidade, mapa de campanha).

```json
{
  "id": "zone_town_act1",
  "type": "zone_enter",
  "condition": { "zone_contains": "Clearfell Encampment" },
  "title": "Checklist de Cidade (Ato 1)",
  "vendor_regex": "movement|spirit|minion",
  "tips": [
    "Verifique vendedores por botas com Movement Speed.",
    "Procure armas/cetros com +1 Nível de Gemas."
  ]
}
```

> **`condition.zone_contains`**: Texto da zona (ex: "Ogham Manor").
> **`vendor_regex`**: Expressão regular para filtrar vendedores (ex: `movement|spirit|minion`). Copie e cole no overlay do ScribeHUD para testar.

---

### 🐉 Tipo 3: `boss_encounter`

Dispara ao entrar na arena de um chefe específico.

```json
{
  "id": "boss_act1_final",
  "type": "boss_encounter",
  "condition": { "zone_contains": "Ogham Manor" },
  "title": "Preparação: Chefe Final do Ato 1",
  "tips": [
    "Garanta resistência de Fogo e Gelo nos anéis antes de iniciar a luta.",
    "Use sua maldição e buffs ofensivos antes do chefe trocar de fase."
  ],
  "coop_tip": "Um jogador segura o agro enquanto o outro aplica exposição/maldição."
}
```

> **`condition.zone_contains`**: Nome da zona com o chefe (ex: "Ogham Manor").
> **`coop_tip`**: Dica para jogadores em dupla ou couch co-op.

---

### 🖥️ Tipo 4: `screen_ocr`

Dispara quando o Apple Vision OCR reconhece um texto na tela (ex: "Forgemaster's Bench").

```json
{
  "id": "screen_forgemaster",
  "type": "screen_ocr",
  "condition": { "text_contains": "Forgemaster's Bench" },
  "title": "Dica de Craft (Forgemaster's Bench)",
  "tips": [
    "Adicione Runas de Resistência Elemental nas armaduras para manter o cap durante a campanha.",
    "Use a Salvage Bench em itens com sockets/quality para acumular Artificer's Shards."
  ]
}
```

> **`condition.text_contains`**: Texto exato ou parcial da interface.
> Funciona com qualquer texto visível na tela (ex: "Chest of the Ancients", "Leatherworker").

---

### Campos Opcionais Úteis

- **`vendor_regex`**: String de busca pronta para lojas (ex: `"movement|spirit|minion"`). Exibe um botão de cópia rápida ao entrar em cidades.
- **`coop_tip`**: Dica extra exibida em destaque para quem joga em dupla ou couch co-op.

---

## 6. Boas Práticas para Guias da Comunidade

- **Seja direto nas `tips`**: Use no máximo **2 a 4 linhas curtas** por trigger para não ocupar espaço demais na tela durante o combate.
- **Marque os Testes de Ascendência**: Crie triggers de `level_up` nos níveis aproximados dos testes (ex: **Níveis 22, 36, 52 e 60**) lembrando quais pontos pegar.
- **Valide o JSON**: Antes de compartilhar, verifique se não há vírgulas sobrando no final de listas usando [jsonlint.com](https://jsonlint.com) ou no Terminal:
  ```bash
  jq . seu_guia.json
  ```

---

## 7. Como Testar e Compartilhar no GitHub (Pull Request)

### Testando no ScribeHUD
1. No ícone do **ScribeHUD** na barra de menus, clique em **Abrir Pasta de Guias...** (`~/Library/Application Support/ScribeHUD/Guides/`) e cole seu `.json`.
2. Clique em **Guias Instalados → Recarregar Pasta de Guias** (ou **Carregar Guia JSON...**) para ativar e testar em jogo.

### Enviando via Pull Request
1. Faça um **Fork** deste repositório.
2. Adicione seu arquivo `.json` validado dentro da pasta `CommunityGuides/`.
3. Abra um **Pull Request** informando no título a classe, ascendência e versão do jogo (ex: `[Guia 1.0] Shadow Assassin - Poison Traps`).
