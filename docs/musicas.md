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

1. Copia o banco para `blastano_musicas.sqlite.copia-migracao`, na mesma pasta, e confere a cópia. Sem cópia, não migra, e o aviso só fala em falta de espaço quando o motivo é esse. A cópia de uma tentativa anterior só é trocada quando a nova está pronta.
2. Numa transação única, sorteia um UUID por música, troca o id nas duas tabelas, confere a quantidade de músicas e blocos e a ligação entre eles, e grava a versão 2. Qualquer falha desfaz tudo e o banco volta à versão 1.
3. Apaga a cópia, só depois de o banco abrir na versão 2. Se a migração falhar, a cópia fica.

Se o banco sumir e sobrar uma cópia, ela é guardada com outro nome (`.copia-migracao-<número>`) em vez de apagada. Uma cópia interrompida no meio também (`.copia-migracao-parcial-<número>`).

A versão 1 criava as tabelas antes de gravar o número da versão. Se o app parou entre as duas coisas, o arquivo tem tabelas da versão 1 e o número 0: ele passa pela mesma migração, com cópia, e as músicas que houver continuam lá. Tabelas de formatos misturados são recusadas, sem gravar nada.

Um banco gravado por uma versão mais nova do app é recusado com um aviso, sem gravar nada. Por isso, depois de atualizar, não volte para uma versão anterior: a versão 1 do app também não abre o banco novo.

### Quando o banco falha

- **Abrir**: o aviso aparece na hora, com **Tentar de novo**. O Drift guarda o erro de abertura, então o botão fecha o banco e abre outra vez, em vez de repetir só a consulta. A repetição automática do Riverpod fica desligada no app todo (`appRoot`, em `main.dart`): com dados locais ela só atrasava o aviso em 38 s. Um provider que use a rede pode ligar a sua com `retry`.
- **Salvar ou apagar**: o editor avisa, mantém o que foi preenchido e deixa tentar de novo.
- **Texto na tela**: só o de `SongsDatabaseException`. Qualquer outro erro vira um texto simples, porque o original traz inglês e SQL.
- **Erro do outro isolate**: no app o banco roda em segundo plano, e o Drift embrulha o erro em `DriftRemoteException`. O repositório o desembrulha com `originalError` (`shared/database/original_error.dart`) antes de a tela olhar o tipo. Teste isso com `NativeDatabase.createBackgroundConnection`: com o banco no mesmo isolate, o erro não vem embrulhado.
- **Diagnóstico**: em modo de depuração, a causa sai no console com o tipo e o código do erro. O texto original não é registrado: pode trazer a letra da música e o caminho com o nome do usuário.

## Direitos autorais

O app não traz músicas prontas. Os testes e as capturas de tela usam letras inventadas. Letras e cifras de terceiros só entram cadastradas pela igreja, que responde pela licença de uso (por exemplo, CCLI).
