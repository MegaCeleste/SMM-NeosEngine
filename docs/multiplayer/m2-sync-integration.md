# Generic M2 Sync Integration

The synchronization layer is independent of content, level loading, and match rules.
It uses the existing TransportAdapter channels (2, 3, 4).

## Runtime wiring

- Once the authority initializes its world in IN_MATCH, call
  NetSessionManager.start_world_sync(GM.submit_external_slot, GM.set_external_slot).
  The session owns the sync object until leaving the match.
- After each completed 60 Hz authority simulation tick, call
  advance_authority_sync(tick, entities, centers, clock_tenths, room_flags).
  Centers are keyed by authenticated peer ID. Each value is a logical Vector2.
- On a thin client, start_world_sync with a PresentationController; sample input
  into PlayerInputFrame and call sync_client.send_input(frame, client_tick).
  Do not advance local authoritative physics. Call sync_client.present(delta)
  during presentation and consume actor_presented with a content-independent
  replica renderer or visual factory. entity_added and entity_removed drive
  replica lifecycle. The game runtime remains responsible for constructing
  replicas and loading the shared static world.
- Core dynamic bases opt in through net_sync_enabled(). Additional dynamic
  entities can override the hook or set net_sync_opt_in.
  Static terrain must leave this flag disabled.

## Wire decisions

The snapshot header and lists follow the milestone specification. Positions
are signed 32-bit quarter pixels; velocity and frame are signed 16-bit fixed
point with 1/16 resolution; scale is signed 16-bit fixed point with 1/256
resolution. Sprite is signed 32-bit, flags are unsigned 16-bit, and extra
is unsigned 32-bit. IDs and ticks are unsigned 32-bit. Byte order is little
endian. A new entity includes all delta fields on its first snapshot.

Channel 2 reserves kinds 250 and 251 for reliable spawn/despawn notifications.
They are advisory because events and snapshots travel on separate channels.
Kinds 0 through 249 are available to higher-level authoritative events.
Snapshot deltas always reference a retained acknowledged baseline, not
the most recently sent packet. The client never applies stale snapshots.

## Focused verification

Run the synthetic M2 smoke (deterministic memory transport, with dropped
unreliable snapshots):

    godot --headless --path port res://tests/test_mp_sync_smoke.tscn

To exercise actual ENet over localhost:

    godot --headless --path port res://tests/test_mp_sync_smoke.tscn -- --enet

Neither command starts the Tier 1 or Tier 2 suite.
