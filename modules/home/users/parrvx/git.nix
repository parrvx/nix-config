{ ... }:
{
  programs.git = {
    enable = true;
    settings = {
      user = {
        name = "parrvx";
        email = "parrvx@gmail.com";
      };
      gpg.format = "ssh";
      user.signingkey = "~/.ssh/id_ed25519.pub";
      commit.gpgsign = true;
    };
  };
}
