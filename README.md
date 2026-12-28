# Blastáno

> *do grego βλαστάνω: germinar, brotar, lançar rebentos*
>
> **Igreja Semeando a Palavra** · *"Quem agradece, cresce"*

O **Blastáno** é um ecossistema unificado para igrejas que combina:

- **Projeção ao vivo** (letras, versículos, avisos, saída para OBS)
- **Gestão de escalas e repertório** (músicas, cifras, setlists, equipes)
- **Leitura bíblica multi-traduções com IA** (offline, acessível para todas as idades)

Ele atende três perfis (**Membro**, **Equipe/Louvor** e **Técnico/Projeção**) no **Desktop** (Windows, macOS, Linux) e no **Mobile** (Android, iOS).

📄 Plano completo: [docs/plano-de-desenvolvimento.md](docs/plano-de-desenvolvimento.md)
🗺️ Roteiro resumido: [docs/roadmap.md](docs/roadmap.md)

## Status

✅ **Fase 1 (MVP 1) entregue**: base do app, design system acessível e Bíblia offline.
🌱 **Fase 2 em andamento:** Etapa 2.1 (músicas e cifras) em revisão.

| Etapa | Situação | PR |
|---|---|---|
| 1.1 Setup, arquitetura e troca de perfis | ✅ Concluída | #22 |
| 1.2 Design system acessível | ✅ Concluída | #24 |
| Ícones novos do app | ✅ Concluído | #25 |
| Build do Windows pelo GitHub Actions | ✅ Concluído | #23 |
| 1.3 Motor bíblico offline (BLIVRE e JFAAL) | ✅ Concluída | #26 |
| 2.1 Cadastro de músicas e cifras com transposição | 🔍 Em revisão | #28 |
| Feature flags, migrações versionadas e teste com usuários reais | ⏳ Em aberto (issues #19, #20, #17) | |

## O que o app já faz

![Tela de escolha de perfil](docs/img/tela-de-perfis.png)

- **Três perfis no mesmo app**: Membro (Culto Hoje, Bíblia, Avisos), Equipe (Repertório, Escalas, Roteiro) e Técnico (Cabine, Bíblia, Ajustes). O perfil escolhido fica salvo e pode ser trocado a qualquer momento.
- **Acessibilidade**: botões `A+`/`A-` (de 90% a 200% do texto), temas Claro, Escuro (cabine) e Alto Contraste, botões de no mínimo 56 px e contraste conferido por teste. Detalhes em [docs/design-system.md](docs/design-system.md).
- **Bíblia offline**, sem precisar de internet:
  - duas traduções livres incluídas: **Bíblia Livre** (BLIVRE) e **Almeida Atualizada Livre** (JFAAL);
  - seletor em grade de livro, capítulo e versículo;
  - comparador lado a lado de duas traduções;
  - busca por referência (`Jo 3:16`, `sl 23`) ou por palavras, sem se importar com acentos;
  - favoritos e anotações locais;
  - o leitor lembra onde você parou.
  Detalhes e licenças em [docs/biblia.md](docs/biblia.md).
- **Músicas e cifras** (Perfil Equipe → Repertório):
  - cadastro com título, artista, tom original, BPM e letra em blocos (Verso, Refrão, Ponte…);
  - acordes em cima da sílaba certa, mesmo com texto grande; dá para colar a cifra com os acordes na linha de cima;
  - troca de tom na hora (−/+ meio tom ou direto no tom desejado) e modo só letra.
  Detalhes em [docs/musicas.md](docs/musicas.md).

As abas de Culto Hoje, Avisos, Escalas, Roteiro e Cabine ainda são telas de espera: ganham conteúdo nas Fases 2 a 4.

## Baixar para Windows

O GitHub Actions compila o app para Windows a cada mudança na `main`.

1. Abra a aba **[Actions → Build Windows](../../actions/workflows/windows.yml)**.
2. No filtro **Branch**, escolha **`main`** e clique na execução mais recente com ✅. Baixe só de execuções da `main`: as de pull request testam código ainda não aprovado.
3. Em **Artifacts**, baixe **blastano-windows** (arquivo .zip).
4. Extraia o .zip numa pasta e abra **`blastano.exe`**. Mantenha os outros arquivos e a pasta `data` junto com o `.exe`.

O arquivo fica disponível por 30 dias depois de cada build. Para gerar um novo a qualquer momento, use o botão **Run workflow** na mesma página, com a branch `main` selecionada. Por enquanto o app não é assinado, então o Windows pode mostrar o aviso do SmartScreen: clique em **Mais informações → Executar assim mesmo**.

## Pilares do produto

| Pilar | Resumo |
|---|---|
| **Unificação** | Um único app para membros, equipe de louvor e técnicos de projeção. |
| **Acessibilidade extrema** | Interface por perfil, botões grandes, `A+`/`A-`, alto contraste e comandos por voz. |
| **Offline-first + LAN** | Durante o culto não depende de internet: o Desktop vira servidor local via WebSockets. |
| **IA assistiva** | Busca semântica, quebra automática de slides, escuta na pregação e geração de avisos. |

## Stack tecnológica

| Camada | Tecnologia |
|---|---|
| Frontend (Desktop + Mobile) | **Flutter (Dart)** |
| Banco local (offline) | **SQLite** via Drift |
| Rede local | **WebSockets + mDNS** |
| Nuvem e autenticação | **Supabase** (PostgreSQL, Auth, Storage, Realtime) |
| Gateway de IA | **Node.js/TypeScript** ou **Python FastAPI** |

## Roteiro em 5 fases

Cada fase entrega um produto funcional e testável. O acompanhamento é feito pelos [Milestones](../../milestones) (uma por fase) e pelas [Issues](../../issues) (uma por etapa).

1. **Fase 1 – Fundação, Design System e Núcleo Offline (MVP 1)**: setup, design system acessível e motor bíblico offline.
2. **Fase 2 – Acervo Musical, Cifras e Gestão de Equipe**: músicas, cifras, setlists, escalas e sincronização com Supabase.
3. **Fase 3 – Motor de Projeção Desktop e Integração OBS**: múltiplas telas, slides, temas e overlay para OBS.
4. **Fase 4 – Conectividade Local (LAN) e Controle Remoto**: descoberta automática, controle remoto e "Acompanhar Telão".
5. **Fase 5 – Camada de Inteligência Artificial**: formatação de letras, busca semântica, voz, escuta na pregação e legendas.

## Boas práticas

- **Feature flags** para recursos avançados (IA por voz, saída OBS).
- **Migrações versionadas** no SQLite, sem nunca apagar dados offline.
- **Telemetria de desempenho** (RAM e FPS) no Desktop.
- **Testes de usabilidade com perfis reais**, incluindo idosos, antes de encerrar as Fases 1 e 4.

## Estrutura do repositório

| Pasta | Conteúdo |
|---|---|
| [`app/`](app/) | App Flutter (Windows, macOS, Linux, Android, iOS) |
| [`docs/`](docs/) | Plano, roteiro, [arquitetura](docs/arquitetura.md), [design system](docs/design-system.md) e [Bíblia](docs/biblia.md) |
| [`tools/bible/`](tools/bible/) | Script que gera os pacotes das traduções da Bíblia |
| [`.github/workflows/`](.github/workflows/) | Testes e build do Windows no GitHub Actions |

Os serviços que vierem depois (ex.: o gateway de IA da Fase 5) ganham pastas próprias ao lado de `app/`.

## Como rodar o app

Pré-requisito: [Flutter](https://docs.flutter.dev/get-started/install) estável (3.50 ou mais novo).

```bash
cd app
flutter pub get
flutter run -d windows   # ou macos, linux, um Android/iOS conectado
flutter test             # testes
flutter analyze          # análise estática
```

Os textos da Bíblia já vêm prontos em `app/assets/bible/`. Só é preciso rodar `tools/bible/build_bible_assets.py` para atualizar ou incluir uma tradução (veja [docs/biblia.md](docs/biblia.md)).

