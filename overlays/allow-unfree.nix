final: prev: {
  config = prev.config // {

    allowUnfreePredicate =
      pkg:
      let
        inherit (final.config) allowUnfreeList;
        name = (builtins.parseDrvName pkg.name).name;
        pname = pkg.pname or name;
      in
      builtins.elem pname allowUnfreeList;

    allowUnfreeList = prev.config.allowUnfreeList or [ ];

  };
}
