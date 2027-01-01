# Dungeons: os andares do abismo

Cada andar é uma dungeon: salas em ordem, inimigos, armadilhas, chefe e tesouro, para uma pessoa ou um grupo. O primeiro está pronto para testar: o **Castelo dos Ocos**.

## Como entrar

No lugar de testes, o portal vermelho fica à esquerda de onde se nasce. Segure E em "Descer".

## 1º andar: Castelo dos Ocos

| Parte | O que acontece |
| --- | --- |
| Ponte | 2 cavaleiros; a grade do castelo sobe |
| Pátio | fecha durante a luta; 2 ondas, com besteiros nas passarelas e o primeiro carrasco |
| Corredor das Lâminas | espinhos, pêndulos e gárgulas que atiram |
| Celas Esquecidas | passagem secreta que sai do pátio e desvia do corredor; tem um baú |
| Salão | 2 ondas; depois, duas alavancas nos mezaninos abrem o portão |
| Escadaria | fonte que cura uma vez e ponto de retorno |
| Trono | o Rei Oco |
| Tesouro | baú do rei e portal de saída |

| Inimigo | Vida | Como luta |
| --- | --- | --- |
| Cavaleiro | 130 | três golpes de espada; no máximo dois atacam a mesma pessoa ao mesmo tempo |
| Besteiro | 85 | atira de longe e recua |
| Carrasco | 280 | machado lento; a pancada no chão tem aviso |
| Rei Oco | 1500 | três fases, chama reforço e tem postura: ao quebrar, fica de joelhos e leva 50% a mais |

Cada pessoa a mais no grupo aumenta a vida dos inimigos em 60%. Área vermelha no chão avisa os golpes fortes. O dash (Q) desvia se for dado na hora. Quem morre volta ao último ponto; se todos caírem, só aquela sala recomeça.

Itens (12, de comum a lendário) dão dano, vida, guarda ou roubo de vida. Valem enquanto a pessoa estiver no servidor: **ainda não são salvos**.

## Arquivos

| Arquivo | Vai para | O que é |
| --- | --- | --- |
| `maps/GeradorCastelo.luau` | `ServerStorage` | constrói o mapa em `Workspace.Castelo` |
| `animations/r6/ModelosInimigos.luau` | `ServerStorage` | o desenho dos quatro inimigos |
| `src/shared/dungeon/Inimigos.luau` | `ReplicatedStorage` | vida, golpes, tempos e sons de cada inimigo |
| `src/shared/dungeon/Itens.luau` | `ReplicatedStorage` | itens e raridades |
| `src/server/dungeon/Masmorra.luau` | `ServerScriptService` | salas, portões, armadilhas, baús, entrada e saída |
| `src/server/dungeon/CerebroInimigos.luau` | `ServerScriptService` | como os inimigos pensam e atacam |
| `src/client/dungeon/MasmorraVisual.client.luau` | `StarterPlayerScripts` | luz, avisos, efeitos, barra do chefe e textos |

Os quatro primeiros e os do servidor são ModuleScript; `MasmorraVisual` é LocalScript. Para construir o mapa, em modo de edição:

```lua
print(require(game.ServerStorage.GeradorCastelo:Clone()).gerar())
```

Os inimigos são criados pelo `GeradorR6`. Gerar o castelo de novo apaga mudanças feitas à mão em `Workspace.Castelo`.

## Mudar ou criar um andar

`Masmorra` lê tudo do mapa. As salas são volumes invisíveis em `Castelo.Salas`; dentro deles, cada ponto tem o nome do inimigo e o atributo `Onda`. Arraste ou duplique no Studio. Atributos da sala: `Titulo`, `Ordem`, `Abre` (portão), `Selo` (parede que fecha), `Alavancas`, `Chefe`, `Porta`. As armadilhas são tags: `Espinhos`, `Pendulo`, `Seteira`.

Hoje só um andar fica ativo por vez, e todos do servidor dividem a mesma dungeon.

## Levar para o jogo publicado

1. Salvar uma cópia do jogo (File > Save to File) e testar nela primeiro.
2. Remontar o R6 pelo [README](../README.md) e copiar os arquivos da tabela.
3. Mudar `ORIGEM`, no começo de `GeradorCastelo`, para um lugar vazio do mapa, e mover `Castelo.PortalEntrada` para o portal do abismo.
4. Enviar as animações à conta dona do jogo e preencher `ASSET_IDS`.

## Falta testar

- duas ou mais pessoas, celular e controle;
- ouvir os sons.

Testado no jogo em 01/01/2027, do portal à volta, com um jogador automático: portais, alavancas, fonte, baú, luz, textos e barra do chefe funcionam. No PC de teste, gravando, ficou entre 35 e 56 quadros por segundo; sem gravar, 60.
