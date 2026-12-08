{ lib, ... }: {
    name = "murmur";
    number = 4;
    needsNetwork = true;
    extraConfig = {
        services.murmur = {
            enable = true;
            users = 10;
            registerHostname = "barking.cdwn.gay";
            registerName = "the gays";
            welcometext = "woof woof arf awruff";
            registerPassword = "yuri";
            password = "ghfdjkyuivcgfnrd542thjw";
            registerUrl = "cdwn.gay";
            openFirewall = true;
            extraConfig = ''
                allowping=true
            '';
        };

        systemd.services.murmur.serviceConfig.RestrictAddressFamilies = lib.mkForce [
            "AF_UNIX"
            "AF_INET"
            "AF_INET6"
            "AF_NETLINK"
        ];
    };
}
