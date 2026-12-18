{
    lib,
    config,
    ...
}:
let
    inherit (lib.options) mkOption;
    inherit (lib.types) bool;

    self = config.modules.development;

    mkEnableWithAll =
        name:
        mkOption {
            type = bool;
            default = self.languageEnvs.enableAll;
            description = "Whether to enable ${name}.";
        };
in
{
    options.modules.development = {
        languageEnvs = {
            enableAll = mkOption {
                type = bool;
                default = false;
                description = "Whether to enable all language environments";
            };

            frc.enable = mkEnableWithAll "frc";
            rust.enable = mkEnableWithAll "rust";
        };
    };
}
