# Beacon — Firestore Data & Security

```text
users/{uid}                       PUBLIC to signed-in users (needed for @username search)
  username, usernameLower, displayName, themeName, isDemo?, createdAt

usernames/{usernameLower}         one doc per name → names can't be claimed twice
  uid

pushTokens/{uid}                  PRIVATE (owner + Worker)
  tokens: [fcmToken, ...]

chats/{uidA_uidB}                 MEMBERS only.  id = the two uids sorted + "_"
  members: [uidA, uidB]
  memberNames: {uid: name}
  lastMessage, lastSenderId, lastMessageAt
  └─ messages/{id}
       senderId, text, type: "text" | "findRequest", sessionId?, createdAt

findSessions/{id}                 MEMBERS only
  chatId, requesterId, targetId, members: [requesterId, targetId]
  memberNames
  status: pending | accepted | declined | cancelled | ended
  locations: { uid: {lat, lng, accuracy, course, updatedAt} }   ← only while accepted
  createdAt, updatedAt
```

## Why locations live on the session, not on the user

- **Consent**: a location only exists inside a session the other person accepted.
- **Privacy**: only the two members can read it; ending the session wipes it.
- **No tracking history**: each person has one `locations.{uid}` entry, overwritten every few seconds.

## Session lifecycle (enforced by `firestore.rules`)

```text
                  target: accept            either: stop
   ┌─────────┐ ─────────────────▶ ┌──────────┐ ──────────────▶ ┌───────┐
   │ pending │                    │ accepted │                 │ ended │  locations = {}
   └─────────┘                    └──────────┘                 └───────┘
     │     │                        ▲      │
     │     │ target: decline        │      │ each person may write ONLY locations.{their uid}
     │     ▼                        └──────┘
     │   ┌──────────┐
     │   │ declined │
     │   └──────────┘
     │ requester: cancel
     ▼
   ┌───────────┐
   │ cancelled │
   └───────────┘
```

Nobody else can read, accept on your behalf, or write your location, even with a modified app.

## Queries without composite indexes

Every list query is a single `where`, and sorting happens in Dart, so **no index setup is needed**:

| Query | Where |
|-------|-------|
| My chats | `chats where members array-contains me` |
| My sessions | `findSessions where members array-contains me` (filtered to open ones in Dart) |
| Messages | `messages orderBy createdAt desc limit 200` |
| Username search | `users where usernameLower >= q and < q + '' limit 20` |

## Known limits

- Changing your display name doesn't rename you inside existing chats (`memberNames` is copied in when the chat is created).
- No read receipts / unread counters yet.
- Location is shared while Beacon is open. Android doesn't keep sharing after the app is swiped away (no background location service).
