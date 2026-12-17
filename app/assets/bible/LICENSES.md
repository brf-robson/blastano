# Licenças dos textos bíblicos

O app só inclui traduções que podem ser redistribuídas legalmente. Os
pacotes `*.tsv.gz` são gerados por `tools/bible/build_bible_assets.py` a
partir das fontes abaixo, em commits fixos.

## Bíblia Livre (BLIVRE)

- © Diego Santos, Mario Sérgio e Marco Teles, fevereiro de 2018.
- Licença: [Creative Commons Atribuição 3.0 Brasil](https://creativecommons.org/licenses/by/3.0/br/)
  ("Reprodução permitida desde que devidamente mencionados fonte e autores").
- Fonte: <https://github.com/blivre/BibliaLivre>, tag `2018.2.0`
  (commit `a386942daee9984c654ebc8cea95ec9d3661b183`), arquivos
  `textos/f4/tr/*.txt` (Novo Testamento do *Textus Receptus*). Página do
  projeto: <https://sites.google.com/site/biblialivre/>.
- Alterações: notas de rodapé e referências cruzadas não incluídas; palavras
  acrescentadas pelos tradutores mantidas sem marcação; títulos dos Salmos
  guardados como versículo 0; espaços normalizados; corrigido "tamb~em" em
  Zacarias 7:13.

## JFAAL – João Ferreira de Almeida Atualizada Livre

- As Escrituras em português são da JFAAL, Copyright © Marcos Cristiano
  Alves Ferreira. Setembro de 2024.
- Licença: [Creative Commons Atribuição 3.0 Brasil](https://creativecommons.org/licenses/by/3.0/br/)
  (pedida no README do projeto) e MIT (arquivo LICENSE do projeto, abaixo).
  Os dois avisos são mantidos.
- Fonte: <https://github.com/BibliaJFAAL/JFAAL>, commit
  `5d41ae97bbe1fee9c48d8a3a36404addbb149621`, arquivo
  `atualizada/1911-JFAAtualizadaLivre.json`. É uma revisão da Almeida de
  1911 (domínio público), feita pelo autor com auxílio de IA.
- Alterações: espaços normalizados.

```
MIT License

Copyright (c) 2024 BibliaJFAAL

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
```

## Não incluídas

ACF, ARC, ARA, NVI, NAA, NTLH e KJA têm direitos reservados pelas editoras e
só podem entrar com licença delas. O banco já separa o texto por tradução
para receber essas versões depois (ver `docs/biblia.md`).
