# Plano de Desenvolvimento: Blastáno — Ecossistema de Projeção, Bíblia e Gestão de Culto com IA

**Identidade e Propósito:**
* **Nome Oficial:** Blastáno *(do grego βλαστάνω — germinar, brotar, lançar rebentos)*
* **Comunidade de Origem:** Igreja Semeando a Palavra
* **Princípio / Assinatura:** *"Quem agradece, cresce"*

Este documento define a arquitetura, as decisões técnicas e o roteiro de desenvolvimento escalável (dividido em Fases e Etapas) para a criação do **Blastáno**, uma plataforma unificada que combina **projeção ao vivo (estilo Holyrics)**, **gestão de escalas e repertório (estilo LouveApp)** e **leitura bíblica multi-traduções com IA**, projetada para ser acessível para todas as idades e robusta para operação técnica, com diversas traduções como: ARC e NVI além de outras em português e outras línguas.

## 1. Visão Geral e Pilares do Produto

* **Unificação:** Um único ecossistema atendendo três perfis distintos (**Membro**, **Equipe/Louvor** e **Técnico/Projeção**) em **Desktop** (Windows/macOS/Linux) e **Mobile** (Android/iOS).

* **Acessibilidade Extrema (Design Universal):** Interface adaptativa por perfil. Para membros (incluindo idosos), botões grandes com rótulos claros, controle visível de tamanho de fonte (`A+`/`A-`), alto contraste e comandos por voz.

* **Arquitetura Offline-First + Rede Local (LAN):** Durante o culto, o sistema não depende de internet. O aplicativo Desktop atua como servidor local via WebSockets para sincronizar projeção e controle remoto na rede Wi-Fi da igreja.

* **IA Assistiva Integrada:** Busca semântica de versículos e músicas, quebra automática de slides, escuta ativa na pregação e geração rápida de avisos visuais.

## 2. Stack Tecnológica Recomendada

* **Frontend Multiplataforma (Desktop + Mobile):** **Flutter (Dart)**

  * *Motivo:* Base de código única (\~95% de reaproveitamento), renderização gráfica nativa de alta performance (60/120 FPS) para vídeos de fundo e transições de slides, além de suporte a múltiplas janelas no Desktop.

* **Banco de Dados Local (Offline):** **SQLite (via Drift)**

  * *Motivo:* Armazenamento ultra-rápido de múltiplas traduções da Bíblia, letras, cifras e roteiros diretamente no dispositivo, com busca instantânea em milissegundos.

* **Comunicação em Rede Local (LAN):** **WebSockets + mDNS (Descoberta Automática)**

  * *Motivo:* Permite que o app mobile encontre o computador da projeção automaticamente no Wi-Fi sem que o técnico precise digitar endereços IP manualmente.

* **Backend Nuvem e Autenticação:** **Supabase (PostgreSQL + Auth + Storage + Realtime)**

  * *Motivo:* Sincronização de escalas, repertórios, avisos e perfis de usuários entre os dispositivos durante a semana.

* **Camada de Inteligência Artificial:** **API Gateway (Node.js/TypeScript ou Python FastAPI)**

  * *Motivo:* Orquestra chamadas para modelos de LLM (busca semântica/formatação) e Speech-to-Text (transcrição de pregação), protegendo chaves de API e gerenciando custos.

## 3. Roteiro de Desenvolvimento Escalável

O projeto **Blastáno** está dividido em **5 Fases**, onde cada fase entrega um produto funcional e testável antes de avançar para a próxima complexidade.

### FASE 1: Fundação, Design System e Núcleo Offline (MVP 1)

**Objetivo:** Construir a base visual acessível, o banco de dados local e o leitor bíblico multi-traduções.

* **Etapa 1.1 – Setup e Arquitetura Base**

  * Configuração do repositório monorepo/modular em Flutter (Windows, macOS, Linux, Android, iOS) com identidade visual **Blastáno** (*Semeando a Palavra — Quem agradece, cresce*).

  * Definição da arquitetura limpa (*Clean Architecture* ou *Feature-first*) separando regras de negócio, dados locais e interface.

  * Implementação do sistema de roteamento e troca dinâmica de perfis (*Membro*, *Equipe*, *Técnico*).

* **Etapa 1.2 – Design System Inclusivo e Acessível**

  * Criação dos componentes base com foco em legibilidade: tipografia escalável globalmente (`A+`/`A-`), temas Claro/Escuro (cabine técnica) e Alto Contraste.

  * Implementação da navegação simplificada para o **Perfil Membro** (máximo de 3 abas inferiores grandes: *Culto Hoje*, *Bíblia*, *Avisos*).

* **Etapa 1.3 – Motor Bíblico Multi-Traduções (Offline)**

  * Estruturação do banco SQLite para suportar múltiplas versões simultâneas (iniciando com traduções de licença livre, a Bíblia Livre e a Almeida Atualizada Livre (JFAAL), estruturadas para receber versões licenciadas como ACF, KJA, ARC e NVI posteriormente). *Correção:* a versão original deste plano citava ACF e KJA como livres, mas elas têm direitos das editoras (ver [biblia.md](biblia.md)).

  * Seletor rápido de Livro, Capítulo e Versículo em grade visual (fácil toque).

  * Comparador lado a lado de duas traduções e sistema de favoritos/anotações locais.

### FASE 2: Acervo Musical, Cifras e Gestão de Equipe

**Objetivo:** Integrar as funcionalidades de organização de culto e preparo da banda (inspirado no LouveApp).

* **Etapa 2.1 – Cadastro Unificado de Músicas**

  * Estrutura de dados única por música contendo: *Título*, *Artista*, *Tom Original*, *BPM*, *Letra estruturada em blocos (Verso, Refrão, Ponte)* e *Cifra sincronizada*.

  * Parser de cifras com transposição automática de tom (`+1` / `-1` semitom) em tempo real para os músicos.

* **Etapa 2.2 – Roteiro de Culto (Setlist) e Escalas**

  * Criação do fluxo de montagem de culto: ordem das músicas, momentos de leitura bíblica, avisos e pregação.

  * Módulo de escalas da equipe (louvor, mídia/projeção, som) com visualização de calendário, bloqueio de datas de indisponibilidade e confirmação de presença em 1 toque.

* **Etapa 2.3 – Sincronização em Nuvem (Supabase)**

  * Autenticação de usuários e vinculação à igreja/organização.

  * Sincronização bidirecional (Local ↔ Nuvem) para que alterações feitas no repertório pelo líder de louvor no celular apareçam automaticamente no computador da cabine.

### FASE 3: Motor de Projeção Desktop e Integração OBS

**Objetivo:** Transformar o aplicativo Desktop do Blastáno em uma mesa de projeção completa (inspirado no Holyrics).

* **Etapa 3.1 – Gerenciamento de Múltiplas Telas**

  * Implementação da janela secundária sem bordas (*borderless fullscreen*) direcionada automaticamente para a saída HDMI/projetor.

  * Interface da cabine dividida em 3 colunas: *Acervo/Bíblia* (esquerda), *Roteiro do Culto* (centro) e *Prévia + Ao Vivo* (direita).

* **Etapa 3.2 – Motor Gráfico de Slides e Temas**

  * Suporte a fundos dinâmicos (cores sólidas, imagens, vídeos em loop MP4) com ajuste automático de sombra/contorno na fonte para leitura perfeita à distância.

  * Controles rápidos de operação: *Tela Preta (Blackout)*, *Limpar Texto (Fundo apenas)*, *Logo da Igreja* e *Alertas de Emergência/Recados discretos* (ex.: aviso de placa de carro no canto da tela).

  * Visão de palco (*Stage Display*) opcional para retorno de letras e cronômetro regressivo para o pregador/banda.

* **Etapa 3.3 – Saída para Transmissão ao Vivo (OBS Studio)**

  * Servidor HTTP local embutido no Desktop servindo uma rota de overlay transparente (`localhost:porta/obs`) com suporte a Chroma Key ou canal Alpha para uso direto como *Browser Source* no OBS Studio.

### FASE 4: Conectividade Local (LAN) e Controle Remoto

**Objetivo:** Conectar o Desktop aos celulares da equipe e dos membros sem depender de internet externa.

* **Etapa 4.1 – Descoberta Automática e Servidor Local**

  * Implementação de protocolo mDNS/UDP Broadcast para que o app mobile detecte o servidor de projeção ativo na rede Wi-Fi com um toque.

  * Canal WebSocket bidirecional de baixa latência para envio de comandos e estado atual do slide.

* **Etapa 4.2 – Modo Controle Remoto (Técnico/Líder)**

  * Espelhamento do roteiro do culto no celular do técnico ou do dirigente, permitindo passar slides de letras e versículos caminhando pelo auditório.

* **Etapa 4.3 – Modo Acompanhamento ao Vivo (Membro)**

  * Sincronização passiva: o membro pode ativar a opção *"Acompanhar Telão"* e ver a letra da música ou o versículo projetado diretamente na tela do próprio celular com fonte ampliada.

### FASE 5: Camada de Inteligência Artificial

**Objetivo:** Introduzir automações inteligentes que reduzem o trabalho manual e aumentam a acessibilidade.

* **Etapa 5.1 – Formatação Automática e Importação de Letras**

  * Colagem de texto bruto da web onde a IA limpa cifras/sujeiras, identifica seções (*Estrofe*, *Refrão*, *Ponte*) e quebra automaticamente em blocos ideais para projeção (2 a 4 linhas por slide).

* **Etapa 5.2 – Busca Semântica e Navegação por Voz**

  * Busca por linguagem natural na Bíblia e no acervo de músicas (ex.: *"versículo sobre não andar ansioso"* ou *"louvor que fala sobre águas tranquilas"*).

  * Botão de comando por voz na tela inicial do Membro e do Técnico para abrir passagens bíblicas sem precisar digitar.

* **Etapa 5.3 – Modo Escuta na Pregação (Detecção em Tempo Real)**

  * Captação opcional do áudio do microfone do pregador no Desktop (usando modelos leves de reconhecimento de fala).

  * Quando uma referência bíblica é citada (ex.: *"Abram em Romanos capítulo 8, versículo 28"*), o sistema exibe um card sugerindo o versículo pronto na tela do técnico para projeção em 1 clique.

* **Etapa 5.4 – Gerador de Avisos e Legendas de Acessibilidade**

  * Transformação de textos informativos da secretaria em slides formatados para o telão e resumos objetivos para o mural do app.

  * Transcrição ao vivo opcional da pregação para exibição em tela ou leitura no celular de membros com deficiência auditiva.

## 4. Boas Práticas de Escalabilidade e Controle

1. **Feature Flags (Chaves de Funcionalidades):** Recursos avançados (como IA por voz ou saída OBS) devem ser ativados por configuração do perfil/igreja, mantendo a interface limpa para quem precisa apenas do básico.

2. **Versionamento de Esquema Local:** Toda alteração no banco SQLite (novas traduções, campos de músicas) deve usar migrações versionadas para nunca apagar dados offline dos usuários nas atualizações.

3. **Telemetria de Desempenho:** Monitorar o uso de memória RAM e FPS no Desktop durante reprodução de vídeos de fundo para garantir estabilidade em computadores mais modestos de igrejas.

4. **Testes de Usabilidade com Perfis Reais:** Antes de encerrar as Fases 1 e 4, validar o fluxo de leitura bíblica e navegação com usuários de diferentes faixas etárias (incluindo idosos) sem intervenção técnica.