{mkProgramModule, ...}: {
  config,
  lib,
  options,
  ...
}: let
  cfg = config.services.magpie;
  execStart = lib.escapeShellArgs ([(lib.getExe cfg.package) "serve"] ++ cfg.extraArgs);
  # magpie finds the agents it configures on PATH, so the service sees the
  # same profiles a login shell does.
  path = lib.concatStringsSep ":" (
    lib.optional (options ? home) "${config.home.profileDirectory}/bin"
    ++ ["/run/wrappers/bin" "/etc/profiles/per-user/%u/bin" "/run/current-system/sw/bin"]
  );
in {
  imports = [
    (mkProgramModule {
      name = "magpie";
      description = "the magpie CLI";
    })
  ];

  options.services.magpie = {
    enable = lib.mkEnableOption "the magpie gateway (`magpie serve`) as a systemd user service";
    package = lib.mkOption {
      type = lib.types.package;
      default = config.programs.magpie.package;
      defaultText = lib.literalExpression "config.programs.magpie.package";
      description = "The magpie package whose `magpie serve` runs the gateway.";
    };
    extraArgs = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [];
      example = ["--web=127.0.0.1:3430"];
      description = "Arguments added after `magpie serve`.";
    };
  };

  config = lib.mkIf cfg.enable (
    if options ? home
    then {
      programs.magpie.enable = lib.mkDefault true;
      systemd.user.services.magpie = {
        Unit.Description = "magpie gateway";
        Service = {
          ExecStart = execStart;
          Environment = ["PATH=${path}"];
          Restart = "on-failure";
          RestartSec = 5;
        };
        Install.WantedBy = ["default.target"];
      };
    }
    else {
      programs.magpie.enable = lib.mkDefault true;
      systemd.user.services.magpie = {
        description = "magpie gateway";
        wantedBy = ["default.target"];
        environment.PATH = lib.mkForce path;
        serviceConfig = {
          ExecStart = execStart;
          Restart = "on-failure";
          RestartSec = 5;
        };
      };
    }
  );
}
