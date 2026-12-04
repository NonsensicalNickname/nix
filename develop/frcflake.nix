{
    description = "terrible stuff indeed";

    inputs = {
        nixpkgs.url = "github:nixos/nixpkgs?ref=nixos-unstable";
    };

    outputs =
        { self, nixpkgs }:
        let
            pkgs = nixpkgs.legacyPackages."x86_64-linux";
        in
        {
            devShells."x86_64-linux".default = pkgs.mkShell {
                packages = with pkgs; [
                    openjdk17
                    gradle
                    (pkgs.writeShellScriptBin "sim" ''
                        ./gradlew build

                        export HALSIM_EXTENSIONS="$PWD/build/jni/release/libhalsim_gui.so"
                        export LD_LIBRARY_PATH="$LD_LIBRARY_PATH:$PWD/build/jni/release"

                        java -jar build/libs/comp-robot.jar
                    '')
                ];

                LD_LIBRARY_PATH = "${pkgs.lib.makeLibraryPath [ pkgs.libGLX ]}";
                JAVA_HOME = "${pkgs.openjdk17}";
            };
        };
}
