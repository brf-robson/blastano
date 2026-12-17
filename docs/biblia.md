# Motor bíblico offline (Etapa 1.3)

Issue #3. Leitura da Bíblia sem internet, com várias traduções, comparação
lado a lado, seletor em grade, busca, favoritos e anotações.

## Traduções incluídas

Só entram textos que podem ser redistribuídos legalmente. Créditos e
licenças completos em [`app/assets/bible/LICENSES.md`](../app/assets/bible/LICENSES.md);
o app mostra o crédito no fim de cada capítulo ("Créditos e licença").

| Sigla | Tradução | Licença | Fonte |
|---|---|---|---|
| BLIVRE | Bíblia Livre (2018, NT do *Textus Receptus*) | CC BY 3.0 Brasil | [blivre/BibliaLivre](https://github.com/blivre/BibliaLivre), tag 2018.2.0 |
| JFAAL | João Ferreira de Almeida Atualizada Livre (2024) | CC BY 3.0 Brasil / MIT | [BibliaJFAAL/JFAAL](https://github.com/BibliaJFAAL/JFAAL) |

ACF, KJA, ARC, ARA e NVI **não** são livres: têm direitos das editoras
(SBTB, Abba Press, SBB, Biblica). O plano citava ACF e KJA como abertas,
mas não são; ficam para quando houver licença.

A JFAAL é uma revisão da Almeida de 1911 (domínio público) feita pelo autor
com auxílio de IA. A Bíblia Livre foi conferida versículo a versículo com a
edição publicada no eBible.org (só diferem num erro de digitação corrigido).

## Como os dados chegam ao app

1. `tools/bible/build_bible_assets.py` baixa as fontes em commits fixos e
   gera `app/assets/bible/<id>.tsv.gz` (livro, capítulo, versículo, texto;
   versículo 0 = título do Salmo). Confere 31.102 versículos por tradução.
2. `app/assets/bible/translations.json` (manifesto) lista as traduções com
   sigla, licença, crédito e `contentVersion`.
3. Na primeira abertura da aba Bíblia, o `BibleImporter` grava tudo no
   SQLite local (poucos segundos; a descompactação roda fora da thread da
   tela). Nas aberturas seguintes, só reimporta se o `contentVersion` mudar.

## Banco (Drift/SQLite)

Arquivo `blastano.sqlite` na pasta de dados do app.

| Tabela | Conteúdo |
|---|---|
| `translations` | uma linha por tradução: sigla, nome, licença, crédito, versão do pacote, se vem no app (`bundled`) |
| `verses` | texto de **todas** as traduções, chave (tradução, livro, capítulo, versículo) |
| `verses_fts` | índice FTS5 da busca (sem diferenciar acentos) |
| `favorites`, `notes` | marcações pessoais por versículo, valem em qualquer tradução |

Livros usam id 1–66 (ordem protestante) e a versificação usual das Bíblias
em português, então o mesmo endereço lê qualquer tradução: é isso que faz o
comparador funcionar com uma consulta simples.

### Versões licenciadas (ARC, NVI...)

A estrutura já recebe outras traduções: basta um pacote no mesmo formato e
uma entrada no manifesto com `bundled: false`. Quando houver contrato com a
editora, o pacote poderá ser baixado (Supabase, Fase 2) em vez de ir dentro
do app, e o importador grava do mesmo jeito.

## Telas

- **Leitor** (aba Bíblia do Membro e do Técnico): capítulo com números
  grandes, botões de capítulo anterior/seguinte, lembra onde parou.
- **Seletor em grade**: livro → capítulo → versículo (opcional), botões que
  crescem com o A+.
- **Comparar**: liga a segunda tradução; em telas largas fica em colunas
  alinhadas por versículo, no celular aparece logo abaixo de cada versículo.
- **Buscar**: aceita referência (`Jo 3:16`, `1 co 13`, `sl 23`) ou
  palavras (`amou o mundo`, sem se importar com acentos).
- **Favoritos e anotações**: tocar num versículo abre Favoritar, Anotar e
  Copiar. A lista fica no botão de marcadores.

## Testes

- `test/features/bible/bible_repository_test.dart`: banco, importador,
  busca, favoritos e anotações.
- `test/features/bible/bundled_translations_test.dart`: os pacotes do app
  têm 66 livros, capítulos certos e 31.102 versículos.
- `test/features/bible/bible_flow_test.dart`: fluxos de tela.
