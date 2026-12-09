{
    inputs',
    self',
    self,
    config,
    lib,
    ...
}:
let
    inherit (self) inputs;
    inherit (lib.attrsets) genAttrs;
    inherit (config) modules;

    configured = modules;
    config' = config;
    flakeroot = toString ../.;

    specialArgs = {
        inherit
            inputs
            self
            inputs'
            config'
            configured
            self'
            flakeroot
            ;
    };
in
{
    home-manager = {
        useGlobalPkgs = true;
        useUserPackages = true;
        extraSpecialArgs = specialArgs;
        users = genAttrs config.modules.system.users (name: ./${name}/home.nix);
    };
}
