// Fills Firestore with demo friends and chats so the app looks lived-in.
//
//   cd tools/seed
//   npm install
//   node seed.js --email you@example.com
//   node seed.js --email you@example.com --near 51.5074,-0.1278
//
// --email   your Beacon account (sign up in the app and pick a username first)
// --near    optional "lat,lng" of where you'll demo. Adds:
//             - Charlie: an ACTIVE session, standing ~120 m north-east of that spot
//             - Dana:    a PENDING Find Me request, ~300 m south-west (accept it to see the compass)
//
// Needs tools/seed/service-account.json:
//   Firebase console → Project settings → Service accounts → Generate new private key
//
// Safe to run again: everything uses fixed ids and is overwritten, not duplicated.

const admin = require("firebase-admin");
const path = require("path");

const args = Object.fromEntries(
  process.argv
    .slice(2)
    .join(" ")
    .split("--")
    .filter(Boolean)
    .map((part) => {
      const [key, ...rest] = part.trim().split(/\s+/);
      return [key, rest.join(" ")];
    }),
);

if (!args.email) {
  console.error("Usage: node seed.js --email you@example.com [--near lat,lng]");
  process.exit(1);
}

admin.initializeApp({
  credential: admin.credential.cert(require(path.join(__dirname, "service-account.json"))),
});

const db = admin.firestore();
const { FieldValue, Timestamp } = admin.firestore;

const DEMO_USERS = [
  { id: "demo_alice", username: "alice", name: "Alice", theme: "Catppuccin Mocha" },
  { id: "demo_bob", username: "bob", name: "Bob", theme: "Gruvbox Dark" },
  { id: "demo_charlie", username: "charlie", name: "Charlie", theme: "Nord" },
  { id: "demo_dana", username: "dana", name: "Dana", theme: "Rose Pine" },
  { id: "demo_eli", username: "eli", name: "Eli", theme: "Kanagawa" },
  { id: "demo_farah", username: "farah", name: "Farah", theme: "Dracula" },
  { id: "demo_gus", username: "gus", name: "Gus", theme: "Monokai" },
  { id: "demo_hana", username: "hana", name: "Hana", theme: "Everforest" },
];

// [who, text] - "me" is you, anything else is the demo friend.
const CONVERSATIONS = {
  demo_alice: [
    ["them", "Are you at the main stage yet?"],
    ["me", "Almost, the queue at security is huge"],
    ["them", "I'm near Gate A, by the merch tent"],
    ["me", "Ok I'll send you a Find Me when I'm in"],
    ["them", "Meet near Gate A 👍"],
  ],
  demo_bob: [
    ["them", "Did you get the tickets?"],
    ["me", "Yep, both in my wallet app"],
    ["them", "Legend. Where are you?"],
  ],
  demo_charlie: [
    ["me", "Lost you after the encore 😅"],
    ["them", "Sharing my location, follow the arrow"],
    ["them", "📍 Tracking Active"],
  ],
  demo_dana: [
    ["them", "Library or the cafe?"],
    ["me", "Cafe, 2nd floor"],
    ["them", "Can't see you, sending a Find Me"],
  ],
  demo_eli: [
    ["them", "Convention hall B is packed"],
    ["me", "I'm at the indie games booth"],
    ["them", "On my way"],
  ],
  demo_farah: [
    ["me", "Food court in 10?"],
    ["them", "Make it 15, the line for the panel is moving slowly"],
  ],
  demo_gus: [
    ["them", "Did you arrive yet?"],
    ["me", "Parking now"],
  ],
  demo_hana: [
    ["them", "Happy birthday!! 🎉"],
    ["me", "Thank you!!"],
    ["them", "See you at the mall later?"],
  ],
};

function chatIdFor(a, b) {
  return [a, b].sort().join("_");
}

/** Moves a lat/lng by some meters north and east. */
function offset([lat, lng], northMeters, eastMeters) {
  const dLat = northMeters / 111320;
  const dLng = eastMeters / (111320 * Math.cos((lat * Math.PI) / 180));
  return [lat + dLat, lng + dLng];
}

function locationMap([lat, lng]) {
  return { lat, lng, accuracy: 8, course: null, updatedAt: FieldValue.serverTimestamp() };
}

async function main() {
  const me = await admin.auth().getUserByEmail(args.email);
  const myProfile = await db.collection("users").doc(me.uid).get();

  if (!myProfile.exists) {
    console.error("That account has no Beacon profile yet. Sign in to the app and pick a username first.");
    process.exit(1);
  }

  const myName = myProfile.data().displayName || myProfile.data().username;
  console.log(`Seeding demo data for ${myName} (${me.uid})`);

  // 1. Demo users + their usernames.
  for (const u of DEMO_USERS) {
    await db.collection("users").doc(u.id).set({
      username: u.username,
      usernameLower: u.username.toLowerCase(),
      displayName: u.name,
      themeName: u.theme,
      isDemo: true,
      createdAt: FieldValue.serverTimestamp(),
    });
    await db.collection("usernames").doc(u.username.toLowerCase()).set({ uid: u.id });
  }
  console.log(`  ✓ ${DEMO_USERS.length} demo users`);

  // 2. One chat per demo user, messages spaced a minute apart, recent first in the list.
  let minutesAgo = 2;
  for (const u of DEMO_USERS) {
    const chatId = chatIdFor(me.uid, u.id);
    const lines = CONVERSATIONS[u.id];

    const start = Date.now() - (minutesAgo + lines.length) * 60 * 1000;
    let last = null;

    for (let i = 0; i < lines.length; i++) {
      const [who, text] = lines[i];
      const senderId = who === "me" ? me.uid : u.id;
      const createdAt = Timestamp.fromMillis(start + i * 60 * 1000);

      await db.collection("chats").doc(chatId).collection("messages").doc(`seed_${i}`).set({
        senderId,
        text,
        type: "text",
        createdAt,
      });

      last = { text, senderId, createdAt };
    }

    await db.collection("chats").doc(chatId).set({
      members: [me.uid, u.id],
      memberNames: { [me.uid]: myName, [u.id]: u.name },
      lastMessage: last.text,
      lastSenderId: last.senderId,
      lastMessageAt: last.createdAt,
      createdAt: FieldValue.serverTimestamp(),
    });

    minutesAgo += 17;
  }
  console.log(`  ✓ ${DEMO_USERS.length} chats with messages`);

  // 3. Optional live Find Me demo around a real spot.
  if (args.near) {
    const center = args.near.split(",").map(Number);
    if (center.length !== 2 || center.some(Number.isNaN)) {
      console.error('--near must look like "51.5074,-0.1278"');
      process.exit(1);
    }

    const sessions = [
      {
        id: "seed_charlie",
        friend: "demo_charlie",
        status: "accepted",
        requesterId: me.uid,
        spot: offset(center, 85, 85), // ~120 m NE
      },
      {
        id: "seed_dana",
        friend: "demo_dana",
        status: "pending",
        requesterId: "demo_dana", // Dana is asking YOU
        spot: offset(center, -210, -210), // ~300 m SW
      },
    ];

    for (const s of sessions) {
      const friend = DEMO_USERS.find((u) => u.id === s.friend);
      const targetId = s.requesterId === me.uid ? s.friend : me.uid;
      const chatId = chatIdFor(me.uid, s.friend);

      await db.collection("findSessions").doc(s.id).set({
        chatId,
        requesterId: s.requesterId,
        targetId,
        members: [s.requesterId, targetId],
        memberNames: { [me.uid]: myName, [s.friend]: friend.name },
        status: s.status,
        // The bot's position is placed up front so the compass has a target.
        locations: { [s.friend]: locationMap(s.spot) },
        createdAt: FieldValue.serverTimestamp(),
        updatedAt: FieldValue.serverTimestamp(),
      });

      await db.collection("chats").doc(chatId).collection("messages").doc(`seed_find`).set({
        senderId: s.requesterId,
        text: "📍 Find Me request",
        type: "findRequest",
        sessionId: s.id,
        createdAt: FieldValue.serverTimestamp(),
      });
    }
    console.log("  ✓ Charlie: active session (~120 m NE), Dana: pending request (~300 m SW)");
  }

  console.log("Done. Open Beacon - the chats appear instantly.");
}

main().catch((e) => {
  console.error(e);
  process.exit(1);
});
