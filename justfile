import "dev/justfile.default"

[doc('Deploy a configuration with deploy-rs (switch; extra args are passed through)')]
_deploy hostname *args:
    just _run "deploy-nixos" {{ hostname }} {{ args }}

[doc('Set a configuration as the next-boot default with deploy-rs (no activation)')]
_deploy_boot hostname *args:
    just _run "deploy-nixos" {{ hostname }} "--boot {{ args }}"

[doc('Preview a deploy with deploy-rs dry-activate')]
_dry_deploy hostname *args:
    just _deploy "{{ hostname }}" "--dry-activate {{ args }}"

[doc('Build the full geekomA5 system closure')]
build-geekomA5 *args:
    just _build nixosConfigurations.geekomA5.config.system.build.toplevel {{ args }}

[doc('Deploy geekomA5 immediately with deploy-rs (switch)')]
deploy-geekomA5 *args:
    just _deploy geekomA5 "{{ args }}"

[doc('Deploy geekomA5 as the next-boot default (reboot required)')]
deploy-boot-geekomA5 *args:
    just _deploy_boot geekomA5 "{{ args }}"

[doc('Preview the geekomA5 deploy without activating')]
dry-deploy-geekomA5 *args:
    just _dry_deploy geekomA5 "{{ args }}"

[doc('Build the installer ISO for a machine (default: minimal)')]
build-iso machine="minimal" *args:
    just _run "build-iso" "{{ machine }}" {{ args }}

[doc('Generate SSH host keys for a machine')]
generate-host-keys:
    just _run generate-host-keys

[doc('Convert SSH host keys from a given folder to AGE')]
convert-host-keys root:
    just _run convert-host-keys {{ root }}

[doc('Enter the OpenTofu development shell')]
shell-tf:
    just _develop tf
