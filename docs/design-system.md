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

O teste `test/core/contrast_test.dart` calcula o contraste dos pares texto/fundo de cada tema e falha se algum ficar abaixo do mínimo.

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

## Navegação do Membro

- Exatamente 3 abas: **Culto Hoje**, **Bíblia** e **Avisos**.
- Sempre embaixo, em qualquer tamanho de tela (inclusive no computador), com barra de 88 px, ícones de 32 px e rótulos em negrito sempre visíveis.
- Equipe e Técnico mantêm barra comum no celular e menu lateral em telas largas.
