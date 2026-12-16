{ myPkgs, ... }:
{
  home.packages = myPkgs.shellEnv.packages;

  programs.bash = {
    enable = true;
    enableCompletion = true;

    # History optimized for Skim (Ctrl+R)
    historyControl = [
      "ignoredups"
      "erasedups"
    ];
    historySize = 10000;
    historyFileSize = 20000;

    # Load environment variables, keybindings (skim/zoxide/carapace), aliases, and y() wrapper
    initExtra = ''
      source ${myPkgs.shellEnv.initScript}
    '';
  };
}
