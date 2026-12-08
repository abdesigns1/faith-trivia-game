# 06 — Multiplayer architecture

## Authority model

PostgreSQL stores the truth. Realtime carries **notifications that state changed**, not the only copy of the match. The client re-fetches an authorized snapshot after joining, reconnecting, or detecting a missed version. Presence is an ephemeral hint for “online”; `room_players` is the durable roster.

```mermaid
sequenceDiagram
  participant H as Host
  participant S as Server/RPC
  participant D as PostgreSQL
  participant R as Realtime
  participant P as Players
  H->>S: start_room(room_id)
  S->>D: lock room; verify host and readiness; create session
  D-->>S: state_version 1 + round deadline
  S->>R: room state changed (version 1)
  R-->>P: state changed
  P->>S: get_session_snapshot()
  S-->>P: public question + server deadline
  P->>S: submit_answer(round_id, option_id)
  S->>D: validate caller, deadline, uniqueness; score
  D-->>S: accepted or stable rejection
  S-->>P: own submission receipt
```

## Room lifecycle

1. Host creates a room for a published multiplayer game. Server creates a high-entropy code and short expiry, sets 2–10 maximum members, and adds host as first member.
2. Join operation checks code, expiry, status, capacity and identity inside one transaction. Duplicate join returns existing membership. Display nickname collisions with a short suffix if necessary.
3. Members toggle ready through RPC. Host can start after at least two active members, all active members ready, and a sufficient question bank. Start is idempotent.
4. The server owns round open/close timestamps and score updates. Clients display a local countdown calculated from the server deadline and a sampled server-time offset. They do not send timer ticks.
5. Finished rooms remain readable to members for results and expire from active lists. Abandoned lobbies close on expiry; an empty room cancels.

## Events and channels

Use one private channel per room, e.g. `room:<uuid>`. Event payloads contain `room_id`, `session_id`, `state_version`, `event_type`, and minimal public data. Do not include answer keys before reveal or other players' private submissions. Configure Realtime Authorization so only current members can subscribe, send/receive permitted Broadcast messages, and publish Presence; disable public channel access for room traffic. Supabase documents [private channel authorization](https://supabase.com/docs/guides/realtime/authorization), [Broadcast](https://supabase.com/docs/guides/realtime/broadcast), and [Presence](https://supabase.com/docs/guides/realtime/presence).

Prefer server/database-originated state events. Browser-originated Broadcast may be used for non-authoritative UI signals, such as a short reaction, only after explicit authorization and rate limiting. A forged browser event must never start a game or award points.

## Failure and race handling

| Situation | Required behavior |
|---|---|
| Duplicate tap / retry | Idempotent function response; unique answer row prevents second score |
| Late answer | Server rejects with `ROUND_CLOSED`; client fetches current snapshot |
| Realtime gap | Compare version numbers and refetch snapshot |
| Player disconnect | Keep seat and submitted answer for a short grace period; show offline hint; allow same Auth identity to reconnect |
| Host disconnect before start | Transfer host to earliest active member after grace period; block start until transfer commits |
| Host disconnect after start | Match continues; round progression is server-clock based |
| Two starts/advances | Row lock and expected-version check make one transition win |
| Room code guessing | High-entropy codes, expiry, throttling, generic invalid-code error |
| Shared church Wi-Fi | Pre-create anonymous identities if practical, test sign-in throttling and 10-device play at the venue |

## MVP test scenarios

Two players, ten players, full room, same player in two tabs, simultaneous final-second answers, refresh mid-round, host closes tab, one player loses Wi-Fi, and two devices click Start together. Verify every participant sees the same question order and final ranking. Record observed latency at the actual venue; tune room size or release scope if needed.
