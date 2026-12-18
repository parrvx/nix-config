{
  pkgs,
  theme,
  ...
}:
let
  qutebrowserConfig = pkgs.writeText "qutebrowser-config.py" ''
    # Ignore autoconfig.yml to keep configuration 100% declarative
    config.load_autoconfig(False)

    # DedSec palette
    bg       = "${theme.bg}"
    bg_alt   = "${theme.bgAlt}"
    fg       = "${theme.fg}"
    fg_muted = "${theme.fgMuted}"
    accent   = "${theme.cyan}"
    accent2  = "${theme.magenta}"
    success  = "${theme.mint}"
    error    = "${theme.red}"
    warning  = "${theme.yellow}"

    # Font (aligned with Foot and Mako)
    c.fonts.default_family = ["JetBrainsMono Nerd Font"]
    c.fonts.default_size = "11pt"

    # Dark webpage preference (avoids white flash on new tabs)
    c.colors.webpage.bg = bg
    c.colors.webpage.preferred_color_scheme = "dark"
    # Uncomment to force dark mode on sites without native dark theme:
    # c.colors.webpage.darkmode.enabled = True

    # Completion menu
    c.colors.completion.fg = fg
    c.colors.completion.odd.bg = bg
    c.colors.completion.even.bg = bg
    c.colors.completion.category.fg = accent
    c.colors.completion.category.bg = bg_alt
    c.colors.completion.category.border.top = accent
    c.colors.completion.category.border.bottom = accent
    c.colors.completion.item.selected.fg = bg
    c.colors.completion.item.selected.bg = accent2
    c.colors.completion.item.selected.border.top = accent2
    c.colors.completion.item.selected.border.bottom = accent2
    c.colors.completion.item.selected.match.fg = warning
    c.colors.completion.match.fg = accent
    c.colors.completion.scrollbar.fg = accent
    c.colors.completion.scrollbar.bg = bg

    # Context menu
    c.colors.contextmenu.menu.bg = bg
    c.colors.contextmenu.menu.fg = fg
    c.colors.contextmenu.selected.bg = accent2
    c.colors.contextmenu.selected.fg = bg
    c.colors.contextmenu.disabled.fg = fg_muted

    # Downloads
    c.colors.downloads.bar.bg = bg
    c.colors.downloads.start.fg = bg
    c.colors.downloads.start.bg = accent
    c.colors.downloads.stop.fg = bg
    c.colors.downloads.stop.bg = success
    c.colors.downloads.error.fg = fg
    c.colors.downloads.error.bg = error

    # Link hints ('f')
    c.colors.hints.fg = bg
    c.colors.hints.bg = accent2
    c.colors.hints.match.fg = warning
    c.hints.border = f"1px solid {accent}"

    # Keyhint
    c.colors.keyhint.fg = fg
    c.colors.keyhint.suffix.fg = accent
    c.colors.keyhint.bg = bg

    # Messages
    c.colors.messages.error.fg = fg
    c.colors.messages.error.bg = error
    c.colors.messages.error.border = error
    c.colors.messages.warning.fg = bg
    c.colors.messages.warning.bg = warning
    c.colors.messages.warning.border = warning
    c.colors.messages.info.fg = accent
    c.colors.messages.info.bg = bg
    c.colors.messages.info.border = accent

    # Prompts
    c.colors.prompts.fg = fg
    c.colors.prompts.bg = bg
    c.colors.prompts.border = f"2px solid {accent}"
    c.colors.prompts.selected.bg = accent2
    c.colors.prompts.selected.fg = bg

    # Statusbar (aligned with Tmux and Helix modes)
    c.colors.statusbar.normal.fg = accent
    c.colors.statusbar.normal.bg = bg
    c.colors.statusbar.insert.fg = bg
    c.colors.statusbar.insert.bg = accent2
    c.colors.statusbar.passthrough.fg = bg
    c.colors.statusbar.passthrough.bg = warning
    c.colors.statusbar.private.fg = fg
    c.colors.statusbar.private.bg = bg_alt
    c.colors.statusbar.command.fg = fg
    c.colors.statusbar.command.bg = bg
    c.colors.statusbar.command.private.fg = fg
    c.colors.statusbar.command.private.bg = bg_alt
    c.colors.statusbar.caret.fg = bg
    c.colors.statusbar.caret.bg = accent
    c.colors.statusbar.caret.selection.fg = bg
    c.colors.statusbar.caret.selection.bg = accent2
    c.colors.statusbar.progress.bg = accent

    # Statusbar URL
    c.colors.statusbar.url.fg = fg
    c.colors.statusbar.url.error.fg = error
    c.colors.statusbar.url.hover.fg = accent
    c.colors.statusbar.url.success.http.fg = warning
    c.colors.statusbar.url.success.https.fg = success
    c.colors.statusbar.url.warn.fg = warning

    # Tabs (aligned with Tmux window-status)
    c.colors.tabs.bar.bg = bg
    c.colors.tabs.indicator.start = accent
    c.colors.tabs.indicator.stop = success
    c.colors.tabs.indicator.error = error
    c.colors.tabs.odd.fg = fg_muted
    c.colors.tabs.odd.bg = bg
    c.colors.tabs.even.fg = fg_muted
    c.colors.tabs.even.bg = bg
    c.colors.tabs.selected.odd.fg = bg
    c.colors.tabs.selected.odd.bg = accent
    c.colors.tabs.selected.even.fg = bg
    c.colors.tabs.selected.even.bg = accent
    c.colors.tabs.pinned.odd.fg = fg_muted
    c.colors.tabs.pinned.odd.bg = bg_alt
    c.colors.tabs.pinned.even.fg = fg_muted
    c.colors.tabs.pinned.even.bg = bg_alt
    c.colors.tabs.pinned.selected.odd.fg = bg
    c.colors.tabs.pinned.selected.odd.bg = accent
    c.colors.tabs.pinned.selected.even.fg = bg
    c.colors.tabs.pinned.selected.even.bg = accent

    c.editor.command = ["footclient", "-e", "hx", "{file}:{line}:{column}"]
    config.bind(",t", "config-cycle content.proxy socks://localhost:9050 system")
    config.bind("<Ctrl-n>", "completion-item-focus next", mode="command")
    config.bind("<Ctrl-p>", "completion-item-focus prev", mode="command")
    c.content.blocking.method = "both"
    c.tabs.show = "never"
    c.qt.args = [
      "enable-gpu-rasterization",
      "enable-zero-copy",
      "ignore-gpu-blocklist",
    ]
  '';

  qutebrowserWithConfig = pkgs.symlinkJoin {
    name = "qutebrowser-configured";
    paths = [ pkgs.qutebrowser ];
    nativeBuildInputs = [ pkgs.makeWrapper ];
    postBuild = ''
      wrapProgram $out/bin/qutebrowser \
        --add-flags "--config-py ${qutebrowserConfig}"
    '';
  };
in
qutebrowserWithConfig.overrideAttrs (oa: {
  meta = (oa.meta or { }) // {
    description = "Customized Qutebrowser with DedSec theme";
    mainProgram = "qutebrowser";
  };
})
