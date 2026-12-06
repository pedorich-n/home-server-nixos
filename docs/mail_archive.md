# Mail archive

Mail is archived by [mbsync](https://isync.sourceforge.io/) from IMAP into Maildir under `/mnt/store/mail/archive`.

## What is synced

- **Gmail:** only `[Gmail]/All Mail` (it already contains Inbox and Sent).
- **Other accounts:** everything except `Junk` and `Trash`.
- **Trash:** accounts with `trash = true` mirror only `Trash`, under `/mnt/store/mail/trash`.

## Layout

One Maildir per folder under `<account>/<folder>`, folder names verbatim, with a single `[Gmail]/All Mail` folder for Gmail.
Trash mirrors use the same layout, always one `Trash` per account.

## Guarantees

Every channel is `Sync Pull` and `Expunge None`: syncs only read the server, and
an upstream deletion merely sets the Maildir `T` flag. Archive channels set `CopyArrivalDate`.
Trash channels omit it so the file mtime records when the message entered Trash.

`mbsync-prune` (daily at 03:50) is the only job that deletes:

```sh
mbsync --all --noop --expunge-near
find /mnt/store/mail/trash \( -path '*/cur/*' -o -path '*/new/*' \) -type f -mtime +30 -delete
mbsync --push-gone --expunge-far trash
```

- The first deletes local archive copies deleted upstream (`--noop` uploads nothing);
- The second deletes local mail older than 30 days;
- The third deletes on the server — the only command that writes remote, and only for `trash` group.

The 30-day clock starts when messages first appear in `trash`.

## Recovery

- The Trash mirror keeps deleted mail for 30 days. It is pull-only, so restoring
  means re-appending the message with webmail or IMAP to the desired folder.
- Restic backs up `/mnt/store/mail` with roughly three months of retention.
