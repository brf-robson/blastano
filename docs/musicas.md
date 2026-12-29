# Músicas e cifras

Decisões da Etapa 2.1 (issue #4). Código em [`app/lib/features/songs/`](../app/lib/features/songs/).

![Música transposta dois semitons acima](img/musica-transposta.png)

## O que a Equipe faz

- **Repertório** (primeira aba do Perfil Equipe): lista em ordem alfabética, busca por título ou artista sem diferenciar acentos ("agua" acha "Água"), botão **Nova música**.
- **Cadastro**: título, artista ou compositor, tom original (os 24 tons, ou "não informado"), BPM (20 a 300) e a letra em blocos. Cada bloco tem um tipo (Introdução, Verso, Pré-refrão, Refrão, Ponte, Instrumental, Final) e pode ser movido para cima/baixo ou removido. Blocos repetidos são numerados na leitura: "Verso 1", "Verso 2".
- **Leitura**: cada acorde aparece em cima da sílaba em que entra. Botões **−** e **+** mudam meio tom na hora; tocar no tom abre a lista para ir direto a outro tom; **Voltar para G** desfaz. O botão de teclado alterna entre cifra e só a letra.

![Cadastro de música](img/editar-musica.png)

## Formato da cifra

O app guarda cada bloco com o acorde no meio da letra, entre colchetes (o mesmo jeito do formato ChordPro):

```
[G]Lança a semente no [D/F#]chão do coração
```

Assim letra e cifra nunca se desencontram: quando a tela é estreita ou o texto está grande, a linha quebra entre palavras e o acorde vai junto com a sua sílaba.

Também dá para **colar a cifra no formato dos sites**, com os acordes na linha de cima, numa fonte monoespaçada:

```
G                   D/F#
Lança a semente no chão do coração
```

Ao salvar, o app encaixa cada acorde na coluna em que estava. Linha só de acordes (introdução, solo) vira uma linha de acordes; marcas como `|`, `-` e `(2x)` são ignoradas.

## Acordes aceitos

Fundamental (`C` a `B`, com `#`/`b` ou `♯`/`♭`), qualidade e baixo: `G`, `Em7`, `C7M`, `D/F#`, `Bb`, `F#m7(b5)`, `A(9)`, `Dsus4`, `E°`, `C7/9`, `Cadd9`. Palavras comuns da letra ("Amor", "Deus", "Bem") não são confundidas com acordes.

## Transposição e grafia

- Sobe ou desce de meio em meio tom, de −11 a +11 (12 volta ao original). A transposição vale só para a sessão: serve para ensaiar sem mudar o tom salvo.
- A grafia das notas segue o **tom de destino**: tons com bemóis na armadura (F, Bb, Eb, Ab, Db; Dm, Gm, Cm, Fm, Bbm, Ebm) usam bemóis, os outros usam sustenidos. Ex.: `G → Ab` dá `D/F# → Eb/G`; `G → A` dá `D/F# → E/G#`.
- Sem tom original informado: sustenidos ao subir, bemóis ao descer.
- Com 0 semitons, nada é reescrito: os acordes aparecem como foram digitados.

## Banco

- Arquivo próprio, `blastano_musicas.sqlite` (Drift), separado do banco da Bíblia: os textos bíblicos podem ser reinstalados a partir do app, as músicas são dados da igreja e vão para a nuvem na Etapa 2.3.
- Tabelas `songs` (com `search_key` e `sort_key` sem acentos, para busca e ordem) e `song_sections` (bloco, posição, tipo e conteúdo). Apagar uma música apaga os blocos.
- O id de cada música é um UUID v4 em texto, sorteado no aparelho. Assim, músicas criadas em aparelhos diferentes não colidem na sincronização da Etapa 2.3. O UUID só identifica: não é segredo nem autoriza acesso.
- Esquema na versão 2 (issue #20).

### Migração da versão 1 para a 2

Na versão 1 o id era um número sequencial. Na primeira abertura com a versão 2, o app:

1. Copia o banco para `blastano_musicas.sqlite.copia-migracao`, na mesma pasta, e confere a cópia. Sem cópia (falta de espaço, por exemplo), não migra. A cópia de uma tentativa anterior só é trocada quando a nova está pronta.
2. Numa transação única, sorteia um UUID por música, troca o id nas duas tabelas, confere a quantidade de músicas e blocos e a ligação entre eles, e grava a versão 2. Qualquer falha desfaz tudo e o banco volta à versão 1.
3. Apaga a cópia, só depois de o banco abrir na versão 2. Se a migração falhar, a cópia fica.

Se o banco sumir e sobrar uma cópia, ela é guardada com outro nome (`.copia-migracao-<número>`) em vez de apagada.

Um banco gravado por uma versão mais nova do app é recusado com um aviso, sem gravar nada. Por isso, depois de atualizar, não volte para uma versão anterior: a versão 1 do app também não abre o banco novo.

## Direitos autorais

O app não traz músicas prontas. Os testes e as capturas de tela usam letras inventadas. Letras e cifras de terceiros só entram cadastradas pela igreja, que responde pela licença de uso (por exemplo, CCLI).
