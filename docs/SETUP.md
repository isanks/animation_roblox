# Preparar outro PC

1. Instale o Git, o Roblox Studio e o Blender 5.3.
2. Clone o projeto:

   ```powershell
   git clone https://github.com/isanks/animation_roblox "$HOME\Documents\animation_roblox"
   ```

3. Configure a identidade dos commits dentro da pasta do projeto:

   ```powershell
   git config user.name "Samuel David"
   git config user.email "109176573+isanks@users.noreply.github.com"
   git lfs install --local
   ```

4. Abra o Roblox Studio, faça login e habilite o servidor MCP nas configurações do Assistant.
5. Com um lugar aberto no Studio, abra esta pasta no Claude Code e aprove o servidor `Roblox_Studio`.
   Ele já está configurado no `.mcp.json`.
6. Confira na sua conta do Claude se os plugins de skills `roblox-dev` e `blender-*` estão ativos.

## Rotina entre os PCs

- Antes de começar: `git pull`
- Ao terminar: commit e `git push`
- Lugares do Studio precisam ser salvos em `places/` ou publicados no Roblox para aparecer no outro PC.
