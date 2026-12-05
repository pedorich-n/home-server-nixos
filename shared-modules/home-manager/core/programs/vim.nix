{
  nixosConfig,
  ...
}:
{
  programs.vim.packageConfigurable = nixosConfig.programs.vim.package;
}
