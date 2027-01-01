# animation_roblox

Projeto de animação e desenvolvimento no Roblox.

## Pastas

- `animations/r6/GeradorR6.luau`: monta o personagem R6 com espada, os controles e as 17 animações (versão atual)
- `src/client/r6`: scripts de movimento, combo, câmera e efeitos do R6
- `src/client/AndarCorrer.client.luau`, `animations/r15`, `blender/r15`: primeira versão, em R15
- `src/server`: scripts do servidor
- `src/shared`: módulos compartilhados
- `blender/prototipos`: testes antigos, como R6 x R15
- `places`: lugares do Roblox Studio (`.rbxl`)

## Controles do R6

WASD anda, Shift corre, Q dá dash na direção do movimento, clique ataca (combo de 4), Alt esquerdo solta ou prende o mouse.

## Remontar o R6 em um lugar novo

1. Copie `GeradorR6.luau` para um ModuleScript `GeradorR6` em `ServerStorage`.
2. Copie os arquivos de `src/client/r6` para `StarterPlayer.StarterCharacterScripts`: `Movimento`, `CameraOmbro` e `Animate` como LocalScript, `Efeitos` como ModuleScript.
3. Na barra de comando do Studio, rode:

   ```lua
   print(require(game.ServerStorage.GeradorR6:Clone()).gerar())
   ```

As animações tocam só dentro do Studio. Para publicar, é preciso enviá-las ao Roblox e preencher `ASSET_IDS` em `Movimento`.
