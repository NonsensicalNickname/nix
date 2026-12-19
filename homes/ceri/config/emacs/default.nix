{
    lib,
    pkgs,
    configured,
    ...
}:
let
    cfg = configured.development.emacs;
    tryPackagesFromList =
        pkgs: names: (map (name: pkgs."${name}" or (throw "${pkgs}.${name} does not exist!")) names);
in
{
    programs.emacs = {
        enable = true;
        package = pkgs.emacs-nox;
        extraConfig = builtins.readFile ./init.el;
        extraPackages =
            epkgs:
            [ epkgs.evil ]
            ++ (
                if cfg.enable then
                    (tryPackagesFromList epkgs cfg.packages)
                    ++ lib.toList (
                        epkgs.treesit-grammars.with-grammars (grammars: tryPackagesFromList grammars cfg.grammars)
                    )
                else
                    [ ]
            );
    };

    services.emacs = {
        enable = true;
    };
}
