# Design system

Decisões da Etapa 1.2 (issue #2). Código em [`app/lib/core/design_system/`](../app/lib/core/design_system/) e [`app/lib/features/appearance/`](../app/lib/features/appearance/).

![Membro com texto grande](img/membro-texto-grande.png)

## Princípios

1. **Ler sem esforço.** O corpo de texto parte de 18 px (o padrão Material é 16) com entrelinha 1,5.
2. **Tocar sem errar.** Todo botão tem no mínimo 56 × 56 px (o Material pede 48).
3. **Cada pessoa ajusta.** Tamanho do texto e tema ficam salvos no aparelho e valem para o app inteiro.
4. **Nada quebra no máximo.** As telas rolam em vez de cortar texto; testes conferem isso com o texto em 200% num celular pequeno.

## Tamanho do texto (A+ / A-)

- Degraus: 90%, 100%, 115%, 130%, 150%, 175% e 200%.
- O valor **multiplica** o tamanho de texto já escolhido no aparelho, com teto final de 300%.
- No Perfil Membro, os botões A- e A+ ficam sempre visíveis no topo. Nos outros perfis e na tela de escolha de perfil, ficam no botão **Aparência** (ícone de contraste), que também mostra a porcentagem atual.
- Os botões A-/A+ e os rótulos da barra de abas do Membro não crescem além de um limite, para a barra superior e as 3 abas continuarem cabendo.

## Temas

| Tema | Uso | Contraste mínimo testado |
|---|---|---|
| Claro | Padrão de dia | 4,5:1 (WCAG AA) |
| Escuro (cabine) | Cabine de projeção no escuro, pouco brilho | 4,5:1 (WCAG AA) |
| Alto contraste | Baixa visão: preto, branco e amarelo, bordas de 2 px em cartões, botões e barras | 7:1 (WCAG AAA) |
| Igual ao aparelho | Segue claro/escuro do sistema e usa o alto contraste se o aparelho pedir | — |

O teste `test/core/contrast_test.dart` calcula o contraste dos pares texto/fundo de cada tema e falha se algum ficar abaixo do mínimo. Ele confere a paleta inteira e também as cores que os componentes mostram na tela: cartões, botões, campos, diálogos, folhas, avisos e seletores de data e de hora. Ficam de fora os elementos desativados, que a WCAG dispensa, e as bordas.

O mês e as setas do calendário usam `onSurfaceVariant` (`datePickerTheme.subHeaderForegroundColor`), porque a cor padrão do Material não atinge o mínimo no Claro nem no Alto contraste.

## Medidas (`tokens.dart`)

- Espaçamentos: `AppSpacing.xs` (4), `sm` (8), `md` (16), `lg` (24), `xl` (32).
- `AppSizes.minTouchTarget` (56), `largeNavigationBarHeight` (88), `largeNavigationIcon` (32), `readableWidth` (640).

Use os tokens em vez de números soltos.

## Componentes

| Componente | Onde | Para quê |
|---|---|---|
| `LargeOptionCard` | `core/design_system/widgets/` | Escolha importante: ícone, título e descrição; o cartão todo é um botão para o leitor de tela. |
| `TextSizeControls` | `features/appearance/presentation/widgets/` | Botões A- e A+ (com porcentagem opcional). |
| `AppearanceButton` / `AppearanceSheet` | `features/appearance/presentation/` | Ajustes de texto e tema. |
| `AdaptiveShell` | `shared/widgets/` | Moldura de cada perfil. |
| `PlaceholderPage` | `shared/widgets/` | Tela provisória que rola com texto grande. |
| `NoticeCard` | `shared/widgets/` | Aviso fixo dentro do conteúdo: ícone, texto e ações opcionais. Rola com a tela e não tem botão de fechar. |
| `MessageView` | `shared/widgets/` | Mensagem no centro da tela para carregando, vazio ou erro, com ação opcional ("Tentar de novo"). |
| `pickDate` / `pickTime` | `shared/widgets/date_time_pickers.dart` | Seletores de data e de hora. Use no lugar de `showDatePicker` e `showTimePicker`. |

## Idioma, data e hora

- O app fica sempre em português do Brasil, seja qual for o idioma do aparelho, e a hora é sempre em 24 h. Isso inclui os seletores e os rótulos automáticos, como "Voltar".
- Com texto acima de 130%, ou acima de 100% em telas com menos de 360 px de largura, `pickDate` e `pickTime` abrem só com campos de digitação. O calendário e o relógio do Flutter não cabem: "11" vira "1" e as horas ficam umas sobre as outras.
- Dentro dos seletores, o texto cresce até 200%.

## Navegação do Membro

- Exatamente 3 abas: **Culto Hoje**, **Bíblia** e **Avisos**.
- Sempre embaixo, em qualquer tamanho de tela (inclusive no computador), com barra de 88 px, ícones de 32 px e rótulos em negrito sempre visíveis.
- Equipe e Técnico mantêm barra comum no celular e menu lateral em telas largas.

## Ícones

![Ícones antes e depois](img/icones-antes-depois.png)

- **Família:** Material Symbols arredondado (pacote `material_symbols_icons`), no lugar do Material Icons antigo. Traço macio, mesmo desenho em todas as plataformas.
- **Um nome por conceito:** use `AppIcons` (`core/design_system/app_icons.dart`), nunca `Icons.*` ou `Symbols.*` direto. Ex.: `AppIcons.serviceToday` (igreja), `AppIcons.bible` (livro aberto), `AppIcons.notices` (megafone), `AppIcons.sermon` (pessoa falando, para Pregação), `AppIcons.projectionBooth` (enviar para a tela).
- **Estado:** a aba inativa mostra o ícone vazado; a selecionada, o mesmo ícone preenchido (`fill: 1`). `ShellDestination` recebe só `icon`.
- **Peso:** 500 (um pouco acima do padrão 400) para leitura fácil; no alto contraste, peso 600 e grau 200, que engrossam o traço sem mudar o tamanho.
- **Marca:** `BrandMark` desenha o broto saindo do livro aberto (`assets/icons/blastano.svg`, grade 24 × 24, uma cor só, segue o `IconTheme`).

### Ícone do app

![Ícone do app](img/icone-app.png)

Broto saindo da Palavra aberta, em verde "broto" com folhas em verde-limão e páginas creme. As fontes ficam em `app/assets/branding/*.svg`:

| Arquivo | Uso |
|---|---|
| `app_icon.svg` | Quadrado cheio: iOS e Android antigo |
| `app_icon_desktop.svg` | Cantos arredondados com margem: Windows, macOS e janela do Linux |
| `app_icon_foreground.svg` | Frente do ícone adaptável do Android (fundo `#2B7330`) |
| `app_icon_monochrome.svg` | Ícone temático do Android 13+ |

Ao mudar um SVG, exporte o PNG de 1024 × 1024 com o mesmo nome e rode `dart run flutter_launcher_icons` dentro de `app/`.
