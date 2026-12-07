lib: {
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
}
