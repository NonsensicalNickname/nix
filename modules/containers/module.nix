{
    config,
    lib,
    ...
}:
let
    inherit (import ../../utils { inherit lib; }) mkContainer;
    cfg = config.modules.containers;
    enabledContainers = cfg.enabledContainers;

    # probably not useful, just do mkIf with hasAttr i think. it can stay for now so
    # that i dont forget though
    prevOr = name: default: if builtins.hasAttr name cfg then cfg.${name} else default;

    containerAttrsets = map (containerFile: (import containerFile) lib) [
        ./murmur.nix
        ./httpd.nix
    ];
in
{
    imports = [
        ./continuwuity.nix
    ];

    boot.enableContainers = cfg.enable;

    networking.nftables.enable = true;
    networking.bridges.br-containers.interfaces = [ ];

    networking.interfaces.br-containers.ipv4.addresses = [
        {
            address = "10.100.0.1";
            prefixLength = 24;
        }
    ];

    security.acme = {
        acceptTerms = true;
        certs."cdwn.gay" = {
            email = "ceridwen@tutamail.com";
            group = config.services.nginx.group;
            extraDomainNames = [
                "matrix.cdwn.gay"
                "barking.cdwn.gay"
            ];
        };
    };

    containers = lib.listToAttrs (
        map (
            containerAttrset:
            let
                container = mkContainer containerAttrset;
            in
            {
                name = container.name;
                value = lib.mkIf (builtins.elem container.name enabledContainers) container.body;
            }
        ) containerAttrsets
    );

    networking.firewall = {
        allowedTCPPorts = [
            80
            443
            8448 # matrix
            7880
            7881
        ];

        allowedUDPPorts = [
            7882
        ];

        interfaces.br-containers = {
            allowedUDPPorts = [ 53 ];
            allowedTCPPorts = [ 53 ];
        };
    };

    networking.nat = {
        enable = true;
        internalInterfaces = [ "br-containers" ];
        externalInterface = "enp0s31f6";

        forwardPorts = [
            {
                sourcePort = 64738;
                destination = "10.100.0.4:64738";
                proto = "tcp";
            }
            {
                sourcePort = 64738;
                destination = "10.100.0.4:64738";
                proto = "udp";
            }
            {
                sourcePort = 7881;
                destination = "10.100.0.2:7881";
                proto = "tcp";
            }
            {
                sourcePort = 7882;
                destination = "10.100.0.2:7882";
                proto = "udp";
            }
        ];
    };

    # nought but nginx below this point !!!
    services.nginx = {
        enable = true;
        recommendedProxySettings = true;
        recommendedTlsSettings = true;
        clientMaxBodySize = "20m";

        virtualHosts = {
            "cdwn.gay" = {
                forceSSL = true;
                enableACME = true;

                locations."/" = {
                    proxyPass = "http://10.100.0.3:80";
                };
            };

            "matrix.cdwn.gay" = {
                forceSSL = true;
                useACMEHost = "cdwn.gay";

                locations = {
                    "/" = {
                        proxyPass = "http://10.100.0.2:6167$request_uri";
                    };

                    "/.well-known/matrix/server" = {
                        extraConfig = ''
                            default_type application/json;
                            return 200 '{"m.server":"matrix.cdwn.gay:443"}';
                        '';
                    };

                    "/.well-known/matrix/client" = {
                        extraConfig = ''
                            default_type application/json;
                            return 200 '
                                {
                                    "m.homeserver": {
                                        "base_url": "https://matrix.cdwn.gay"
                                    },
                                    "m.identity_server": {
                                        "base_url": "https://matrix.cdwn.gay"
                                    },
                                    "org.matrix.msc3575.proxy": {
                                        "url": "https://matrix.cdwn.gay"
                                    },
                                    "org.matrix.msc4143.rtc_foci": [
                                        {
                                            "type": "livekit",    "livekit_service_url": "https://matrix.cdwn.gay/livekit/jwt"
                                        }
                                    ]
                                } 
                            ';
                        '';
                    };

                    "^~ /livekit/jwt/" = {
                        priority = 400;
                        proxyPass = "http://10.100.0.2:${toString config.services.lk-jwt-service.port}/";
                    };

                    "^~ /livekit/sfu/" = {
                        extraConfig = ''
                            proxy_send_timeout 120;
                            proxy_read_timeout 120;
                            proxy_buffering off;

                            proxy_set_header Accept-Encoding gzip;
                            proxy_set_header Upgrade $http_upgrade;
                            proxy_set_header Connection "upgrade";
                        '';

                        priority = 400;
                        proxyPass = "http://10.100.0.2:${toString config.services.livekit.settings.port}/";
                        proxyWebsockets = true;
                    };
                };
            };
        };
    };
}
