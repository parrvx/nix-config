{
  pkgs,
  lib ? pkgs.lib,
  shellEnv,
  ...
}:
let
  visLspc = pkgs.fetchFromGitHub {
    owner = "fischerling";
    repo = "vis-lspc";
    rev = "v0.1.5";
    hash = "sha256-tU/WP6bbIBAgJFSy3cU0GIxUFbQ/+poBSzqZTN8D3Oo=";
  };

  visrcLua = pkgs.writeText "visrc.lua" ''
        require('vis')
        local lspc = require('plugins/vis-lspc')

        -- LSP integrado ao Skim
        lspc.menu_cmd = 'sk'
        lspc.highlight_diagnostics = 'line'
        lspc.ls_map = {
          markdown = {
            name = 'zk',
            cmd = 'zk lsp',
            roots = { '.zk' },
          },
          nix = {
            name = 'nil',
            cmd = 'nil',
            roots = { 'flake.nix', 'default.nix', '.git' },
          },
          python = {
            name = 'pyright',
            cmd = 'pyright-langserver --stdio',
            roots = { 'pyproject.toml', 'setup.py', '.git' },
          },
        }

        -- Função auxiliar para rodar TUI (sk/rg) suspendendo o curses de forma limpa
        local function fuzzy_pick(cmd)
          local status, out = vis:pipe("", cmd, true)
          vis:redraw()
          if status == 0 and out then
            return out:gsub("%s+$", "")
          end
          return nil
        end

        -- Configurações globais e atalhos (executados uma vez na inicialização)
        vis.events.subscribe(vis.events.INIT, function()
          vis:command('set theme default-256')
          vis:command('set escdelay 10')

          -- <Space>f : Fuzzy finder de arquivos com preview via bat
          vis:map(vis.modes.NORMAL, "<Space>f", function()
            local file = fuzzy_pick(
              "fd --type f --hidden --follow --exclude .git | " ..
              "sk --preview 'bat --style=numbers --color=always --line-range :200 {} 2>/dev/null'"
            )
            if file and file ~= "" then
              vis:command("e " .. file)
            end
          end, "Fuzzy find files")

          -- <Space>/ : Busca de texto no projeto (ripgrep + skim) pulando direto para a linha
          vis:map(vis.modes.NORMAL, "<Space>/", function()
            local match = fuzzy_pick(
    	  "rg --line-number --no-heading --color=always --smart-case ''' | " ..
              "sk --ansi --delimiter : --preview 'bat --style=numbers --color=always --highlight-line {2} {1}'"
            )
            if match and match ~= "" then
              local file, line = match:match("^([^:]+):(%d+):")
              if file and line then
                vis:command("e " .. file)
                vis:command(line)
              end
            end
          end, "Fuzzy grep in project")

          -- <Space>b : Alternar entre buffers abertos
          vis:map(vis.modes.NORMAL, "<Space>b", function()
            local list = {}
            for win in vis:windows() do
              if win.file and win.file.name then
                table.insert(list, win.file.name)
              end
            end
            if #list > 0 then
              local status, out = vis:pipe(table.concat(list, "\n") .. "\n", "sk --prompt='Buffer: '", true)
              vis:redraw()
              if status == 0 and out and out ~= "" then
                vis:command("e " .. out:gsub("%s+$", ""))
              end
            end
          end, "Switch open buffer")

          -- <Space>w / <Space>q : Salvar e sair rápido
          vis:map(vis.modes.NORMAL, "<Space>w", ":w<Enter>", "Save file")
          vis:map(vis.modes.NORMAL, "<Space>q", ":q<Enter>", "Quit window")

          -- Atalhos LSP (espelhando o Helix)
          vis:map(vis.modes.NORMAL, "gd", ":lspc-definition<Enter>", "Go to definition")
          vis:map(vis.modes.NORMAL, "K", ":lspc-hover<Enter>", "LSP hover documentation")
          vis:map(vis.modes.NORMAL, "<Space>a", ":lspc-code-action<Enter>", "LSP code actions")
          vis:map(vis.modes.NORMAL, "<Space>r", ":lspc-rename<Enter>", "LSP rename symbol")
          vis:map(vis.modes.NORMAL, "<Space>F", ":lspc-format<Enter>", "LSP format buffer")
        end)

        -- Configurações por janela/buffer
        vis.events.subscribe(vis.events.WIN_OPEN, function(win)
          vis:command('set number on')
          vis:command('set relativenumber on')
          vis:command('set cursorline on')
          vis:command('set autoindent on')
          vis:command('set expandtab on')
          vis:command('set tabwidth 2')
          vis:command('set colorcolumn 80')
        end)
  '';

  visConfigDir = pkgs.runCommand "vis-config-dir" { } ''
    mkdir -p "$out/plugins"
    cp -r ${pkgs.vis}/share/vis/* "$out/"
    chmod -R u+w "$out"
    cp "${visrcLua}" "$out/visrc.lua"
    cp -r "${visLspc}" "$out/plugins/vis-lspc"
  '';

  visWithConfig = pkgs.symlinkJoin {
    name = "vis-configured";
    paths = [ pkgs.vis ];
    nativeBuildInputs = [ pkgs.makeWrapper ];
    postBuild = ''
      wrapProgram $out/bin/vis \
        --set VIS_PATH "${visConfigDir}" \
        --prefix PATH : "${shellEnv.binPath}:${
          lib.makeBinPath (
            with pkgs;
            [
              zk
              nil
              pyright
              wl-clipboard-rs
            ]
          )
        }"
    '';
  };
in
visWithConfig.overrideAttrs (oa: {
  meta = (oa.meta or { }) // {
    description = "Customized Vis editor";
    mainProgram = "vis";
  };
})
