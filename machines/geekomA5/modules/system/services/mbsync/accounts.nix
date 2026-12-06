{
  lib,
  ...
}:
let
  gmailPatterns = [
    # Gmail exposes every message once per label plus once in All Mail, so syncing
    # the label folders duplicates the whole archive. All Mail is the complete
    # non-spam, non-trash set (it includes Inbox and Sent Mail), so sync only it.
    # NOTE: the "[Gmail]" prefix is localized by the account's UI language.
    ''"[Gmail]/All Mail"''
  ];

  purelymailPatterns = [
    # Everything except the server's junk and trash folders.
    "*"
    "INBOX"
    "!Junk"
    "!Trash"
  ];
in
{
  options.custom.mail.mbsyncAccounts = lib.mkOption {
    type = lib.types.attrsOf (
      lib.types.submodule {
        options = {
          tlsType = lib.mkOption {
            type = lib.types.enum [
              "None"
              "IMAPS"
              "STARTTLS"
            ];
            default = "IMAPS";
          };

          patterns = lib.mkOption {
            type = lib.types.nullOr (lib.types.listOf lib.types.str);
            default = null;
            description = "Archive channel patterns; null leaves the account unarchived.";
          };

          trash = lib.mkOption {
            type = lib.types.bool;
            default = false;
            description = "Mirror the server's Trash folder for expiry by mbsync-prune.";
          };
        };
      }
    );
    default = { };
  };

  config.custom.mail.mbsyncAccounts = {
    email_1 = {
      patterns = gmailPatterns;
    };
    email_2 = {
      patterns = gmailPatterns;
    };
    email_3 = {
      patterns = gmailPatterns;
    };

    email_4 = {
      tlsType = "STARTTLS";
      patterns = purelymailPatterns;
      trash = true;
    };
    email_5 = {
      tlsType = "STARTTLS";
      patterns = purelymailPatterns;
      trash = true;
    };

    email_6 = {
      tlsType = "STARTTLS";
      trash = true;
    };
  };
}
