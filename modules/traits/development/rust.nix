{
    lib,
    config,
    pkgs,
    inputs,
    ...
}:
let
    cfg = config.modules.development.languageEnvs.rust;
in
{
    config = lib.mkIf cfg.enable {
        nixpkgs.overlays = [ inputs.fenix.overlays.default ];
        environment.systemPackages = [
            (pkgs.fenix.complete.withComponents [
                "cargo"
                "clippy"
                "rust-src"
                "rustc"
                "rustfmt"
            ])
            pkgs.rust-analyzer
        ];

        modules.development.emacs.packages = [ "rust-mode" ];
    };
}
