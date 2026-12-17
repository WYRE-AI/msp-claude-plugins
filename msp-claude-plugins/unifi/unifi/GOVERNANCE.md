# UniFi plugin — governance and safety model

Unofficial. Community-built plugin for UniFi Cloud Site Manager through Conduit.
Not affiliated with Ubiquiti.

## PII and topology

`unifi_list_devices` returns MAC addresses, IPs, and hostnames — admin-gated.
SD-WAN tools expose network topology — admin-gated. Share output only with
people allowed to see that customer's network.

## Litigation hold

Never recommend permanently deleting sites, hosts, or devices from UniFi.
Archive evidence; changes happen in the UniFi console under the operator's
process.
