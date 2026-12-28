# Roteiro do Blastáno
Resumo das fases e etapas. Detalhes em [plano-de-desenvolvimento.md](plano-de-desenvolvimento.md). Acompanhe pelos Milestones e Issues do repositório.

**Situação atual:** Fase 1 concluída. Etapa 2.1 em revisão. Próximo passo: Etapa 2.2.

## Fase 1 – Fundação, Design System e Núcleo Offline (MVP 1)

**Objetivo:** Construir a base visual acessível, o banco de dados local e o leitor bíblico multi-traduções.

✅ **Concluída** (PRs #22, #24, #25, #26; build do Windows no PR #23). Ainda em aberto no milestone: feature flags (#19), migrações versionadas (#20) e teste de usabilidade com perfis reais (#17).

### Etapa 1.1 – Setup e Arquitetura Base
- [x] Configurar repositório monorepo/modular em Flutter (Windows, macOS, Linux, Android, iOS) com identidade visual Blastáno (Semeando a Palavra — Quem agradece, cresce)
- [x] Definir arquitetura limpa (Clean Architecture ou Feature-first) separando regras de negócio, dados locais e interface
- [x] Implementar roteamento e troca dinâmica de perfis (Membro, Equipe, Técnico)

### Etapa 1.2 – Design System Inclusivo e Acessível
- [x] Criar componentes base com tipografia escalável globalmente (A+/A-)
- [x] Temas Claro/Escuro (cabine técnica) e Alto Contraste
- [x] Navegação simplificada do Perfil Membro (máx. 3 abas grandes: Culto Hoje, Bíblia, Avisos)

### Etapa 1.3 – Motor Bíblico Multi-Traduções (Offline)
- [x] Estruturar banco SQLite (Drift) para múltiplas versões simultâneas, começando pelas traduções livres Bíblia Livre (BLIVRE) e Almeida Atualizada Livre (JFAAL) e preparado para versões licenciadas (ACF, KJA, ARC, NVI...)
- [x] Seletor rápido de Livro, Capítulo e Versículo em grade visual
- [x] Comparador lado a lado de duas traduções
- [x] Favoritos e anotações locais
- [x] Busca por referência ou por palavras (extra)

> **Nota sobre licenças:** o plano original citava ACF e KJA como traduções abertas, mas elas **não são livres** (direitos da SBTB e da Abba Press). Só entram no app com licença da editora. Ver [biblia.md](biblia.md).

## Fase 2 – Acervo Musical, Cifras e Gestão de Equipe

**Objetivo:** Integrar as funcionalidades de organização de culto e preparo da banda.

### Etapa 2.1 – Cadastro Unificado de Músicas
- [x] Modelo de música: Título, Artista, Tom Original, BPM, letra em blocos (Verso, Refrão, Ponte) e cifra sincronizada
- [x] Parser de cifras com transposição automática de tom (+1/-1 semitom) em tempo real
- [x] Colar cifra com acordes na linha de cima, escolher o tom direto e mostrar só a letra (extra)

Detalhes em [musicas.md](musicas.md).

### Etapa 2.2 – Roteiro de Culto (Setlist) e Escalas
- [ ] Fluxo de montagem de culto: ordem das músicas, leituras bíblicas, avisos e pregação
- [ ] Módulo de escalas (louvor, mídia/projeção, som) com calendário
- [ ] Bloqueio de datas de indisponibilidade
- [ ] Confirmação de presença em 1 toque

### Etapa 2.3 – Sincronização em Nuvem (Supabase)
- [ ] Autenticação de usuários e vinculação à igreja/organização
- [ ] Sincronização bidirecional Local ↔ Nuvem (repertório editado no celular aparece na cabine)

## Fase 3 – Motor de Projeção Desktop e Integração OBS

**Objetivo:** Transformar o aplicativo Desktop em uma mesa de projeção completa.

### Etapa 3.1 – Gerenciamento de Múltiplas Telas
- [ ] Janela secundária borderless fullscreen direcionada automaticamente para a saída HDMI/projetor
- [ ] Interface da cabine em 3 colunas: Acervo/Bíblia, Roteiro do Culto, Prévia + Ao Vivo

### Etapa 3.2 – Motor Gráfico de Slides e Temas
- [ ] Fundos dinâmicos (cor sólida, imagem, vídeo MP4 em loop) com sombra/contorno automático na fonte
- [ ] Controles rápidos: Tela Preta, Limpar Texto, Logo da Igreja
- [ ] Alertas de emergência / recados discretos no canto da tela
- [ ] Stage Display opcional com retorno de letras e cronômetro regressivo

### Etapa 3.3 – Saída para Transmissão ao Vivo (OBS Studio)
- [ ] Servidor HTTP local embutido com rota de overlay transparente (localhost:porta/obs)
- [ ] Suporte a Chroma Key ou canal Alpha para uso como Browser Source no OBS

## Fase 4 – Conectividade Local (LAN) e Controle Remoto

**Objetivo:** Conectar o Desktop aos celulares da equipe e dos membros sem depender de internet externa.

### Etapa 4.1 – Descoberta Automática e Servidor Local
- [ ] Protocolo mDNS/UDP Broadcast para o mobile detectar o servidor de projeção com um toque
- [ ] Canal WebSocket bidirecional de baixa latência para comandos e estado do slide

### Etapa 4.2 – Modo Controle Remoto (Técnico/Líder)
- [ ] Espelhar o roteiro do culto no celular do técnico ou dirigente
- [ ] Passar slides de letras e versículos pelo celular

### Etapa 4.3 – Modo Acompanhamento ao Vivo (Membro)
- [ ] Opção "Acompanhar Telão": ver no celular a letra ou versículo projetado, com fonte ampliada

## Fase 5 – Camada de Inteligência Artificial

**Objetivo:** Introduzir automações inteligentes que reduzem o trabalho manual e aumentam a acessibilidade.

### Etapa 5.1 – Formatação Automática e Importação de Letras
- [ ] Colar texto bruto da web e a IA limpar cifras/sujeiras
- [ ] Identificar seções (Estrofe, Refrão, Ponte)
- [ ] Quebrar automaticamente em blocos de 2 a 4 linhas por slide

### Etapa 5.2 – Busca Semântica e Navegação por Voz
- [ ] Busca por linguagem natural na Bíblia e no acervo de músicas
- [ ] Botão de comando por voz na tela inicial do Membro e do Técnico

### Etapa 5.3 – Modo Escuta na Pregação (Detecção em Tempo Real)
- [ ] Captação opcional do áudio do pregador com modelo leve de reconhecimento de fala
- [ ] Detectar referências bíblicas citadas e sugerir o versículo em um card para projeção em 1 clique

### Etapa 5.4 – Gerador de Avisos e Legendas de Acessibilidade
- [ ] Transformar textos da secretaria em slides para o telão e resumos para o mural do app
- [ ] Transcrição ao vivo opcional da pregação para tela ou celular (deficiência auditiva)
