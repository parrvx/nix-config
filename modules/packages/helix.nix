{
  pkgs,
  lib ? pkgs.lib,
  ...
}:
let
  tomlFormat = pkgs.formats.toml { };

  configToml = tomlFormat.generate "config.toml" {
    theme = "dark-synthwave";
    editor = {
      line-number = "relative";
      scrolloff = 7;
      mouse = false;
      idle-timeout = 250;
      auto-completion = true;
      search.smart-case = false;
      completion-trigger-len = 2;
      soft-wrap.enable = true;
      cursor-shape = {
        insert = "block";
        normal = "block";
        select = "underline";
      };
      lsp = {
        display-messages = true;
        display-inlay-hints = true;
      };
    };
  };

  languagesToml = tomlFormat.generate "languages.toml" {
    language-server = {
      markdown-oxide.command = "markdown-oxide";
      nil.command = "nil";
      pyright = {
        command = "pyright-langserver";
        args = [ "--stdio" ];
      };
    };
    language = [
      {
        name = "markdown";
        language-servers = [ "markdown-oxide" ];
        roots = [ ".obsidian" ];
      }
      {
        name = "nix";
        language-servers = [ "nil" ];
      }
      {
        name = "python";
        # Uses pyright only when inside the python devShell
        language-servers = [ "pyright" ];
      }
    ];
  };

  helixConfigDir = pkgs.runCommand "helix-config-dir" { } ''
    mkdir -p "$out/helix"
    cp "${configToml}" "$out/helix/config.toml"
    cp "${languagesToml}" "$out/helix/languages.toml"
  '';

  helixWithConfig = pkgs.symlinkJoin {
    name = "helix-configured";
    paths = [ pkgs.helix ];
    nativeBuildInputs = [ pkgs.makeWrapper ];
    postBuild = ''
      wrapProgram $out/bin/hx \
        --set XDG_CONFIG_HOME "${helixConfigDir}" \
        --prefix PATH : ${
          lib.makeBinPath (
            with pkgs;
            [
              markdown-oxide
              nil
            ]
          )
        }
    '';
  };
in
helixWithConfig.overrideAttrs (oa: {
  meta = (oa.meta or { }) // {
    description = "Customized Helix editor";
    mainProgram = "hx";
  };
})
