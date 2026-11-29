{ inputs, ... }:

{
  imports = [ inputs.hermes-agent.homeManagerModules.default ];

  home.username = "nettzsu";
  home.homeDirectory = "/home/nettzsu";
  home.stateVersion = "26.05";

  programs.hermes-agent.enable = true;

  services.hermes-agent = {
    enable = true;
    gateway.enable = true;
    settings.model.default = "upstage/solar-mini4:free";
    environmentFiles = [ "/home/nettzsu/.config/hermes/env" ];
  };
}
