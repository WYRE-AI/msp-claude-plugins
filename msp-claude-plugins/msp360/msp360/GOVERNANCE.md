# MSP360 plugin — governance and safety model

Unofficial. Community-built plugin for MSP360 through Conduit.

## Writes

`msp360_start_plan` and `msp360_stop_plan` affect live backup runs. Call them
only after the human explicitly approves the computer HID and plan id.

## Deletes

No delete tools are documented on this connector. Still never recommend
permanently deleting backup history or computers from the console without the
operator's own change process. Archive evidence; never delete for litigation
hold convenience.
