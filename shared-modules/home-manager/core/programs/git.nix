{
  nixosConfig,
  ...
}:
{
  programs.git.package = nixosConfig.programs.git.package;
}
