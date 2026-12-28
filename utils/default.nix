{ lib, ... }:
let
    inherit (lib) mkMerge mkIf;
in
{
    mkIfElse =
        pred:
        { body, elseBody }:
        (mkMerge [
            (mkIf pred body)
            (mkIf (!pred) elseBody)
        ]);

    mkContainer =
        {
            name,
            number,
            needsNetwork ? false,
            allowedTCPPorts ? [ ],
            allowedUDPPorts ? [ ],
            extraConfig ? { },
            bindMounts ? { },
            ...
        }:
        {
            inherit name;
            body = {
                autoStart = true;
                privateNetwork = true;
                inherit bindMounts;

                hostBridge = "br-containers";
                localAddress = "10.100.0.${toString number}/24";

                config =
                    {
                        config,
                        ...
                    }:
                    mkMerge [
                        extraConfig
                        {
                            networking = mkMerge [
                                {
                                    firewall = {
                                        inherit allowedTCPPorts;
                                        inherit allowedUDPPorts;
                                    };
                                }
                                (mkIf needsNetwork {
                                    useHostResolvConf = lib.mkForce false;
                                    nameservers = [ "10.100.0.1" ];

                                    defaultGateway = {
                                        address = "10.100.0.1";
                                        interface = "eth0";
                                    };
                                })
                            ];

                            system.stateVersion = config.system.nixos.release;
                        }
                    ];
            };
        };
}
