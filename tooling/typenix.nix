{ self, inputs, ... }: {

  perSystem = { system, pkgs, ... }: {

    checks.typenix =
      pkgs.runCommand "typenix-check"
        { nativeBuildInputs = [ inputs.typenix.packages.${system}.typenix ]; }
        ''

          # Set up the project sources.
          cp -r ${self} ./src
          chmod -R +w ./src
          cd ./src

          # Run typenix against the project, creating the output dir if successful.
          typenix --noEmit
          touch $out

        '';

  };

}
