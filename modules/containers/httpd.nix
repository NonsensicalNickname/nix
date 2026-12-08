{ ... }: {
    name = "httpd";
    number = 3;
    allowedTCPPorts = [
        80
        443
    ];
    extraConfig = {
        services.httpd = {
            enable = true;
            adminAddr = "ceridwen@tutamail.com";
        };
    };
    nginxHost = {
        name = "cdwn.gay";
        value = {
            forceSSL = true;
            enableACME = true;

            locations."/" = {
                proxyPass = "http://10.100.0.3:80";
            };
        };
    };
}
