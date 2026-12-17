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
| Banco local (offline) | **SQLite** via Drift ou Isar |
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
| [`docs/`](docs/) | Plano, roteiro, [arquitetura](docs/arquitetura.md) e [design system](docs/design-system.md) |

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

## Status

🌱 Fase 1 em andamento: base do app e troca de perfis (Etapa 1.1) e design system acessível (Etapa 1.2) prontos.
