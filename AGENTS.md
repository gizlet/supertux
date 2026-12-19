# SuperTux for Gizlet

Keep upstream game code and data in the pinned source archive. Put build rules
in `game/`, launcher code in `app/`, and Store materials in `store/`. Use
`scripts/dev.sh` for builds, smoke checks and packages.

`app/session` bind-mounts `/run/pipewire` read-only into the game's root when
it exists and sets `PIPEWIRE_RUNTIME_DIR`, `PIPEWIRE_CONFIG_DIR`,
`PIPEWIRE_MODULE_DIR` and `SPA_PLUGIN_DIR` (Runtime 1 paths), so sound reaches
the system's PipeWire. Keep both, for root and the app's own user;
`app/input_test.sh` checks them.
