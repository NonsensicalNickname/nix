{ pkgs, ... }:
let
    keyFile = "/run/livekit.key";
    lk-jwt-port = 8080;
    livekit-port = 7880;
in
{
    name = "continuwuity";
    number = 2;

    needsNetwork = true;
    allowedTCPPorts = [
        6167
        8448
        7881
        livekit-port
        lk-jwt-port
    ];
    allowedUDPPorts = [
        7882
    ];

    extraConfig = {
        services.matrix-continuwuity = {
            enable = true;
            settings = {
                global = {
                    server_name = "matrix.cdwn.gay";
                    allow_registration = true;
                    registration_token = "543ut43utw%$#%^$5"; # TODO secret
                    allow_encryption = true;
                    allow_federation = true;
                    allow_room_creation = false;
                    trusted_servers = [ "matrix.org" ]; # TODO expand
                    address = [ "0.0.0.0" ];
                    new_user_displayname_suffix = "";

                    well_known = {
                        server = "matrix.cdwn.gay:443";
                        client = "https://matrix.cdwn.gay";
                    };

                    matrix_rtc = {
                        foci = [
                            {
                                type = "livekit";
                                livekit_service_url = "https://matrix.cdwn.gay/livekit/jwt";
                            }
                        ];
                    };

                    # TODO section
                    auto_join_rooms = [ ];
                    admins_list = [ "@ceridwen:matrix.cdwn.gay" ];
                };
            };
        };

        services.livekit = {
            enable = true;
            openFirewall = true;
            inherit keyFile;
            settings.rtc = {
                tcp_port = 7881;
                udp_port = 7882;
                port_range_start = 0;
                port_range_end = 0;
                use_external_ip = true;
            };
        };

        services.lk-jwt-service = {
            enable = true;
            livekitUrl = "wss://matrix.cdwn.gay/livekit/sfu";
            inherit keyFile;
        };

        systemd.services.livekit-key = {
            before = [
                "lk-jwt-service.service"
                "livekit.service"
            ];

            wantedBy = [ "multi-user.target" ];
            path = with pkgs; [
                livekit
                coreutils
                gawk
            ];

            script = ''
                echo "Key missing, generating key"
                echo "lk-jwt-service: $(livekit-server generate-keys | tail -1 | awk '{print $3}')" > "${keyFile}"
            '';

            serviceConfig.Type = "oneshot";
            unitConfig.ConditionPathExists = "!${keyFile}";
        };

        systemd.services.lk-jwt-service.environment = {
            LIVEKIT_FULL_ACCESS_HOMESERVERS = "matrix.cdwn.gay";
            LIVEKIT_REMOTE_CAN_PUBLISH_HOMESERVERS = "*";
        };
    };
    nginxHost = {
        name = "matrix.cdwn.gay";
        value = {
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
                    proxyPass = "http://10.100.0.2:${toString lk-jwt-port}/";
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
                    proxyPass = "http://10.100.0.2:${toString livekit-port}/";
                    proxyWebsockets = true;
                };
            };
        };
    };
}
