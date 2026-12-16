{
  pkgs,
  lib ? pkgs.lib,
  theme,
  ...
}:
let
  tomlFormat = pkgs.formats.toml { };

  configToml = tomlFormat.generate "config.toml" {
    theme = "dedsec";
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

  dedsecThemeToml = tomlFormat.generate "dedsec.toml" {
    # Tree-sitter syntax highlighting
    "attribute" = theme.violet;
    "comment" = {
      fg = theme.fgMuted;
      modifiers = [ "italic" ];
    };
    "constant" = theme.violet;
    "constant.character.escape" = theme.magenta;
    "constructor" = theme.yellow;
    "function" = theme.cyan;
    "function.macro" = theme.magenta;
    "keyword" = {
      fg = theme.magenta;
      modifiers = [ "bold" ];
    };
    "label" = theme.cyan;
    "namespace" = theme.yellow;
    "operator" = theme.magenta;
    "punctuation" = theme.fgMuted;
    "special" = theme.cyan;
    "string" = theme.mint;
    "tag" = theme.magenta;
    "type" = theme.yellow;
    "variable" = theme.fg;
    "variable.builtin" = {
      fg = theme.violet;
      modifiers = [ "italic" ];
    };
    "variable.parameter" = "#d4d4e8";

    # Markdown / Obsidian (markdown-oxide)
    "markup.heading" = {
      fg = theme.magenta;
      modifiers = [ "bold" ];
    };
    "markup.bold" = {
      fg = theme.fg;
      modifiers = [ "bold" ];
    };
    "markup.italic" = {
      fg = theme.fg;
      modifiers = [ "italic" ];
    };
    "markup.link.url" = {
      fg = theme.cyan;
      underline.style = "line";
    };
    "markup.raw" = theme.mint;

    # Git diff indicators
    "diff.plus" = theme.mint;
    "diff.minus" = theme.red;
    "diff.delta" = theme.cyan;

    # LSP diagnostics (gutter icons & curly underlines)
    "error" = theme.red;
    "warning" = theme.yellow;
    "info" = theme.cyan;
    "hint" = theme.violet;

    "diagnostic.error".underline = {
      color = theme.red;
      style = "curl";
    };
    "diagnostic.warning".underline = {
      color = theme.yellow;
      style = "curl";
    };
    "diagnostic.info".underline = {
      color = theme.cyan;
      style = "curl";
    };
    "diagnostic.hint".underline = {
      color = theme.violet;
      style = "curl";
    };
    "diagnostic.unnecessary".modifiers = [ "dim" ];
    "diagnostic.deprecated".modifiers = [ "crossed_out" ];

    # Editor chrome
    "ui.background".bg = theme.bg;
    "ui.text" = theme.fg;
    "ui.text.focus" = {
      fg = theme.bg;
      bg = theme.cyan;
      modifiers = [ "bold" ];
    };
    "ui.selection".bg = theme.bgSel;
    "ui.cursorline.primary".bg = theme.bgAlt;
    "ui.linenr" = theme.fgMuted;
    "ui.linenr.selected" = {
      fg = theme.cyan;
      modifiers = [ "bold" ];
    };
    "ui.window" = theme.bgSel;

    # Mode-aware cursors and statusline
    "ui.cursor.normal" = {
      fg = theme.bg;
      bg = theme.cyan;
    };
    "ui.cursor.insert" = {
      fg = theme.bg;
      bg = theme.magenta;
    };
    "ui.cursor.select" = {
      fg = theme.bg;
      bg = theme.yellow;
    };
    "ui.cursor.match" = {
      fg = theme.bg;
      bg = theme.violet;
      modifiers = [ "bold" ];
    };

    "ui.statusline" = {
      fg = theme.fg;
      bg = theme.bgAlt;
    };
    "ui.statusline.inactive" = {
      fg = theme.fgMuted;
      bg = theme.bg;
    };
    "ui.statusline.normal" = {
      fg = theme.bg;
      bg = theme.cyan;
      modifiers = [ "bold" ];
    };
    "ui.statusline.insert" = {
      fg = theme.bg;
      bg = theme.magenta;
      modifiers = [ "bold" ];
    };
    "ui.statusline.select" = {
      fg = theme.bg;
      bg = theme.yellow;
      modifiers = [ "bold" ];
    };

    # LSP completion, hover popups, and inlay hints
    "ui.popup" = {
      fg = theme.fg;
      bg = theme.bgAlt;
    };
    "ui.menu" = {
      fg = theme.fg;
      bg = theme.bgAlt;
    };
    "ui.menu.selected" = {
      fg = theme.bg;
      bg = theme.magenta;
      modifiers = [ "bold" ];
    };
    "ui.help" = {
      fg = theme.fg;
      bg = theme.bgAlt;
    };
    "ui.virtual.inlay-hint" = {
      fg = theme.fgMuted;
      modifiers = [ "italic" ];
    };
    "ui.virtual.whitespace" = "#252535";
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
    mkdir -p "$out/helix/themes"
    cp "${configToml}" "$out/helix/config.toml"
    cp "${languagesToml}" "$out/helix/languages.toml"
    cp "${dedsecThemeToml}" "$out/helix/themes/dedsec.toml"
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
    description = "Customized Helix editor with DedSec theme";
    mainProgram = "hx";
  };
})
