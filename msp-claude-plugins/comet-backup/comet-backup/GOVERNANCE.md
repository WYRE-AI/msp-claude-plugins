# Comet Backup plugin — governance and safety model

Unofficial. Community-built plugin for Comet Backup through Conduit. Not
affiliated with, endorsed by, or sponsored by Comet Backup.

## Safety

- Read-only tool surface. No deletes, restores, or console shutdown.
- Storage credentials (`ReadWriteKey` and similar) are stripped by the
  connector; never ask the model to recover them.
- Customer `serverUrl` is SSRF-checked by the sidecar; still never paste
  tokens into chat.

## Litigation hold

Archive evidence; never recommend permanently deleting backup jobs, users, or
storage configuration.
