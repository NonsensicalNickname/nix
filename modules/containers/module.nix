{
    inputs,
    config,
    pkgs,
    lib,
    ...
}:
let
    inherit (import ../../utils { inherit lib; }) mkContainer;
    cfg = config.modules.containers;
    enabledContainers = cfg.enabledContainers;

    containerAttrsets =
        map
            (
                containerFile:
                (import containerFile) {
                    inherit inputs;
                    inherit config;
                    inherit pkgs;
                    inherit lib;
                }
            )
            [
                ./murmur.nix
                ./web
                ./continuwuity.nix
                # ./iocaine.nix
                ./cgit
            ];

    containersWithAttr = attr: lib.filter (container: lib.hasAttr attr container) containerAttrsets;

    aggregateAttrs = attr: map (container: container.${attr}) (containersWithAttr attr);
in
{
    boot.enableContainers = cfg.enable;

    networking.nftables.enable = true;
    networking.bridges.br-containers.interfaces = [ ];

    networking.interfaces.br-containers.ipv4.addresses = [
        {
            address = "10.100.0.1";
            prefixLength = 24;
        }
    ];

    networking.firewall = {
        allowedTCPPorts = lib.flatten (aggregateAttrs "allowedTCPPorts");
        allowedUDPPorts = lib.flatten (aggregateAttrs "allowedUDPPorts");

        # something something dns
        interfaces.br-containers = {
            allowedUDPPorts = [ 53 ];
            allowedTCPPorts = [ 53 ];
        };
    };

    services.nginx = lib.mkIf cfg.enable {
        enable = true;
        recommendedProxySettings = true;
        recommendedTlsSettings = true;
        clientMaxBodySize = "20m";

        virtualHosts = lib.listToAttrs (aggregateAttrs "nginxHost");
    };

    security.acme = lib.mkIf cfg.enable {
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

    networking.nat = lib.mkIf cfg.enable {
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
            {
                sourcePort = 2222;
                destination = "10.100.0.5:22";
                proto = "tcp";
            }
        ];
    };
}
