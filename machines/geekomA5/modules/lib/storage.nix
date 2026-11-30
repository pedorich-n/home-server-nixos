{
  _module.args.storageLib = rec {
    store = "/mnt/store";
    external = "/mnt/external";

    storePath = rel: "${store}/${rel}";
    externalDataset = name: "${external}/${name}";
  };
}
