# Arquitetura do app

Decisões da Etapa 1.1 (issue #1). Valem para todo o app Flutter em [`app/`](../app/).

## Bibliotecas

| Papel | Escolha | Por quê |
|---|---|---|
| Estado e injeção de dependências | [Riverpod](https://riverpod.dev) | Sem `BuildContext` para ler estado, fácil de testar com overrides. |
| Rotas | [go_router](https://pub.dev/packages/go_router) | Rotas por URL, redirecionamento (guarda de perfil) e abas com estado (`StatefulShellRoute`). |
| Preferências locais | shared_preferences | Guarda o perfil escolhido no dispositivo. |
| Banco local | Drift (SQLite) | Bíblia offline e marcações (Etapa 1.3, ver [biblia.md](biblia.md)); repertório de músicas num arquivo próprio (Etapa 2.1, ver [musicas.md](musicas.md)). Esquemas versionados, ver [Migrações dos bancos](#migrações-dos-bancos). |

## Pastas (feature-first + camadas limpas)

```
app/lib/
├── main.dart            # inicialização (carrega preferências, ProviderScope)
├── app/                 # montagem do app: MaterialApp e roteador
│   └── router/          # rotas, guarda de perfil
├── core/                # coisas transversais sem regra de negócio
│   ├── brand/           # textos da identidade Blastáno
│   ├── storage/         # acesso a armazenamento local
│   └── design_system/   # temas, medidas e componentes base (ver design-system.md)
├── shared/widgets/      # widgets reaproveitados por várias features
└── features/
    └── <feature>/
        ├── domain/       # entidades e contratos (sem Flutter, sem banco)
        ├── data/         # implementações dos contratos (SQLite, prefs, Supabase)
        └── presentation/ # telas, widgets e controllers (Riverpod)
```

Regras:

- `domain/` não importa nada de `data/` nem de `presentation/`.
- `presentation/` fala com `data/` só por providers que expõem o contrato do `domain/`.
- Uma feature não importa o interior de outra; o que for comum sobe para `shared/` ou `core/`.

## Migrações dos bancos

Cada banco Drift tem versão própria (`schemaVersion`) e o esquema de cada versão fica em `app/drift_schemas/`. Um esquema já publicado não muda: o CI barra. Para alterar tabelas:

1. Mude as tabelas e suba o `schemaVersion`.
2. Em `app/`, rode `dart run build_runner build` e `dart run drift_dev make-migrations`, e versione o que for gerado (`*.g.dart`, `*.steps.dart`, `drift_schemas/` e `test/drift/`).
3. Escreva o passo da migração e testes com dados inventados, incluindo falha no meio.

Regras, seguidas pelo banco de músicas (`songs_migration.dart`):

- copiar o banco antes e só apagar a cópia depois do sucesso;
- rodar os passos e gravar a versão numa transação única, com `foreign_keys` desligado antes dela e religado no fim;
- conferir contagens e chaves estrangeiras antes de confirmar, com exceções e não `assert`;
- recusar banco mais novo que o app, sem gravar nada.

O banco da Bíblia ainda está na versão 1, sem migração.

## Perfis e roteamento

- Três perfis (`UserProfile`): **Membro** (`/membro`), **Equipe** (`/equipe`) e **Técnico** (`/tecnico`). Cada um tem sua área com abas próprias.
- O perfil escolhido fica salvo no dispositivo. Na próxima abertura, o app vai direto para a área dele.
- A guarda (`resolveRedirect`, em `app/router/app_router.dart`) leva para `/perfil` quando não há perfil e impede abrir a área de outro perfil.
- Trocar de perfil (menu no topo ou tela `/perfil`) muda o estado no `ProfileController` e o roteador leva à área nova sozinho.
- Navegação adaptativa: barra inferior no celular, trilho lateral a partir de 840 px de largura (desktop/tablet).

Por enquanto qualquer pessoa pode escolher qualquer perfil. A restrição de Equipe e Técnico a usuários autorizados vem com a autenticação (Etapa 2.3).
