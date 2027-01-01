{
    lib,
    config,
    pkgs,
    ...
}:
let
    cfg = config.modules.development.languageEnvs.haskell;
in
{
    config = lib.mkIf cfg.enable {
        environment.systemPackages = [
            pkgs.ghc
            pkgs.ormolu
        ];

        modules.development.emacs.packages = [ "haskell-mode" ];
    };
}
