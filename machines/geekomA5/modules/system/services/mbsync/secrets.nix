{
  config,
  lib,
  storageLib,
  ...
}:
let
  accounts = config.custom.mail.mbsyncAccounts;
  archiveDir = storageLib.storePath "mail/archive";
  trashDir = storageLib.storePath "mail/trash";

  resolved = lib.mapAttrsToList (name: account: {
    email = config.sops.placeholder."mbsync/accounts/${name}/email";
    inherit name account;
  }) accounts;

  mkAccount =
    {
      email,
      account,
      name,
    }:
    ''
      IMAPAccount ${email}
      Host ${config.sops.placeholder."mbsync/accounts/${name}/imap"}
      User ${email}
      Pass ${config.sops.placeholder."mbsync/accounts/${name}/password"}
      TLSType ${account.tlsType}

      IMAPStore ${email}-remote
      Account ${email}
    '';

  mkArchive =
    {
      email,
      account,
      ...
    }:
    ''
      MaildirStore ${email}-local
      SubFolders Verbatim
      # The trailing "/" is important
      Path ${archiveDir}/${email}/
      Inbox ${archiveDir}/${email}/Inbox

      Channel ${email}
      Far :${email}-remote:
      Near :${email}-local:
      Patterns ${lib.concatStringsSep " " account.patterns}
      # Automatically create missing mailboxes locally
      Create Near
      # Never delete mail locally
      Expunge None
      # Only pull changes from the remote server
      Sync Pull
      # Preserve the original arrival date when copying messages
      CopyArrivalDate yes
      # Save the synchronization state files in the relevant directory
      SyncState *
    '';

  mkTrash =
    {
      email,
      ...
    }:
    ''
      MaildirStore ${email}-trash-local
      SubFolders Verbatim
      # The trailing "/" is important
      Path ${trashDir}/${email}/
      Inbox ${trashDir}/${email}/Inbox

      Channel ${email}-trash
      Far :${email}-remote:
      Near :${email}-trash-local:
      Patterns Trash
      # Automatically create missing mailboxes locally
      Create Near
      # The only remote deletion is mbsync-prune's --push-gone
      Sync Pull
      Expunge None
      # No CopyArrivalDate: the local file mtime records when the message entered
      # Trash, which is the grace period clock for mbsync-prune.
      SyncState *
    '';

  trashChannels = lib.concatMap (a: lib.optional a.account.trash "${a.email}-trash") resolved;

  sections =
    (lib.concatMap (
      a:
      [
        "# Account ${a.email} start"
        (mkAccount a)
      ]
      ++ lib.optional (a.account.patterns != null) (mkArchive a)
      ++ lib.optional a.account.trash (mkTrash a)
      ++ [ "# Account ${a.email} end\n" ]
    ) resolved)
    ++ lib.optional (trashChannels != [ ]) ''
      Group trash
      Channels ${lib.concatStringsSep " " trashChannels}
    '';
in
{
  sops.templates."mbsync/mbsyncrc" = {
    content = lib.concatStringsSep "\n" sections;
  };

  sops.templates."mbsync/env" = {
    content = ''
      ACCOUNTS="${lib.concatStringsSep " " (map (a: a.email) resolved)}"
    '';
  };
}
