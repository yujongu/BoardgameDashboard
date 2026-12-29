import {
  DocumentReference,
  DocumentSnapshot,
  FieldValue,
  Timestamp,
  Transaction,
} from "firebase-admin/firestore";
import { db } from "./db";
import { GameStatsDocument, StatsDocument, UserLibraryDocument } from "./types";

// ─── TWO-PHASE TRANSACTION CONTRACT ──────────────────────────────────────────
//
// Every write transaction must follow this strict two-phase structure:
//
//   PHASE 1 — READ:
//     Counters need no read — FieldValue.increment + merge creates and
//     increments in one write. Snapshots are for what Firestore cannot do
//     blind: firstPlayedAt ("set if absent") and lastPlayedAt ("keep the later
//     date"). When a play is edited or deleted, lastPlayedAt comes from a query
//     for the latest play left (latestOtherPlay).
//     Fetch all snapshots before any writes.
//
//   PHASE 2 — WRITE:
//     Helpers are pure write-only functions — they call tx.set/update/delete.
//     No tx.get() calls may occur in this phase.
//
// This guarantees compliance with the Firestore Admin SDK constraint:
//   "Firestore transactions require all reads to be executed before all writes."
//   (throws synchronously inside tx.get() when _writeBatch is non-empty)
//
// Read budget per transaction:
//   createPlay  →  1 tx.getAll() containing N stats + N gameStats + N library docs
//                  (N = registered participants)
//   deletePlay  →  the same docs, plus 2 latestOtherPlay queries per user
//   updatePlay  →  library docs, plus 1 latestOtherPlay query per user and
//                  1 per (user, game) touched
//
// See createPlay.ts for the smallest complete example.
//
// ─────────────────────────────────────────────────────────────────────────────

// ─── Derived document refs ────────────────────────────────────────────────────

export const statsRef = (userId: string): DocumentReference =>
  db.collection("stats").doc(userId);

export const gameStatsRef = (userId: string, gameId: string): DocumentReference =>
  db.collection("stats").doc(userId).collection("gameStats").doc(gameId);

export const userLibraryRef = (userId: string, gameId: string): DocumentReference =>
  db.collection("users").doc(userId).collection("library").doc(gameId);

// ─── lastPlayedAt ─────────────────────────────────────────────────────────────

/** The later of two dates, either of which may be missing. */
export function laterOf(
  a: Timestamp | undefined,
  b: Timestamp | undefined
): Timestamp | undefined {
  if (!a || !b) return a ?? b;
  return a.toMillis() >= b.toMillis() ? a : b;
}

/**
 * Date of the user's latest play other than `playId`, optionally of one game.
 * Phase 1 only: this is a transactional read.
 * Co-op plays are not told apart: a game is either co-op or competitive.
 */
export async function latestOtherPlay(
  tx: Transaction,
  playId: string,
  userId: string,
  gameId?: string
): Promise<Timestamp | undefined> {
  let query = db
    .collection("plays")
    .where("participantIds", "array-contains", userId);
  if (gameId !== undefined) query = query.where("gameId", "==", gameId);

  // Two, because the latest may be the very play being changed.
  const snap = await tx.get(query.orderBy("playedAt", "desc").limit(2));
  return snap.docs.find((doc) => doc.id !== playId)?.get("playedAt");
}

// ─── Stats helpers ────────────────────────────────────────────────────────────

/**
 * Increments aggregated lifetime stats for a user.
 * Creates the stats document on first call (FieldValue.increment + merge).
 * `snap` must be fetched in Phase 1.
 */
export function incrementStats(
  tx: Transaction,
  ref: DocumentReference,
  snap: DocumentSnapshot,
  isWinner: boolean,
  playedAt: Timestamp
): void {
  tx.set(
    ref,
    {
      totalGamesPlayed: FieldValue.increment(1),
      totalWins: FieldValue.increment(isWinner ? 1 : 0),
      lastPlayedAt: laterOf(snap.get("lastPlayedAt"), playedAt),
    },
    { merge: true }
  );
}

/**
 * Decrements aggregated lifetime stats for a user by pre-computed counts.
 * `count` = number of plays being removed; `wins` = number of those that were wins.
 * `snap` must be fetched in Phase 1. Values are clamped at 0.
 * `lastPlayedAt` = the latest play left, from latestOtherPlay in Phase 1.
 * No-op if the document does not exist.
 */
export function decrementStats(
  tx: Transaction,
  ref: DocumentReference,
  snap: DocumentSnapshot,
  count: number,
  wins: number,
  lastPlayedAt: Timestamp | undefined
): void {
  if (!snap.exists) return;

  const data = snap.data() as StatsDocument;
  tx.update(ref, {
    totalGamesPlayed: Math.max(0, data.totalGamesPlayed - count),
    totalWins: Math.max(0, data.totalWins - wins),
    lastPlayedAt: lastPlayedAt ?? FieldValue.delete(),
  });
}

/**
 * Increments the lifetime cooperative session counter for a user.
 * Creates the stats document on first call (FieldValue.increment + merge).
 * `snap` must be fetched in Phase 1.
 *
 * Co-op deliberately writes nothing else — no library, gameStats, or win data —
 * so this counter is the only lifetime record that a co-op session happened.
 */
export function incrementCoopPlays(
  tx: Transaction,
  ref: DocumentReference,
  snap: DocumentSnapshot,
  playedAt: Timestamp
): void {
  tx.set(
    ref,
    {
      totalCoopPlays: FieldValue.increment(1),
      lastPlayedAt: laterOf(snap.get("lastPlayedAt"), playedAt),
    },
    { merge: true }
  );
}

/**
 * Decrements the lifetime cooperative session counter by `count`.
 * `snap` must be fetched in Phase 1. Clamped at 0, and a no-op when the
 * document (or the field, on stats written before it existed) is absent.
 */
export function decrementCoopPlays(
  tx: Transaction,
  ref: DocumentReference,
  snap: DocumentSnapshot,
  count: number,
  lastPlayedAt: Timestamp | undefined
): void {
  if (!snap.exists) return;

  const data = snap.data() as StatsDocument;
  tx.update(ref, {
    totalCoopPlays: Math.max(0, (data.totalCoopPlays ?? 0) - count),
    lastPlayedAt: lastPlayedAt ?? FieldValue.delete(),
  });
}

// ─── Game Stats helpers ───────────────────────────────────────────────────────

/**
 * Increments (or creates) the per-user per-game stats document.
 * `gameId` is derived from ref.id. `gameName` is refreshed as a snapshot
 * on every call so it stays current if the game is renamed.
 * `snap` must be fetched in Phase 1.
 */
export function incrementGameStats(
  tx: Transaction,
  ref: DocumentReference,
  snap: DocumentSnapshot,
  gameName: string,
  isWinner: boolean,
  playedAt: Timestamp
): void {
  tx.set(
    ref,
    {
      gameId: ref.id,
      gameName,
      playCount: FieldValue.increment(1),
      winCount: FieldValue.increment(isWinner ? 1 : 0),
      lastPlayedAt: laterOf(snap.get("lastPlayedAt"), playedAt),
    },
    { merge: true }
  );
}

/**
 * Decrements the per-user per-game stats document by pre-computed counts.
 * `count` = number of plays being removed; `wins` = number of those that were wins.
 * `snap` must be fetched in Phase 1. Values are clamped at 0.
 * `lastPlayedAt` = the latest play of this game left.
 * No-op if the document does not exist.
 */
export function decrementGameStats(
  tx: Transaction,
  ref: DocumentReference,
  snap: DocumentSnapshot,
  count: number,
  wins: number,
  lastPlayedAt: Timestamp | undefined
): void {
  if (!snap.exists) return;

  const data = snap.data() as GameStatsDocument;
  tx.update(ref, {
    playCount: Math.max(0, data.playCount - count),
    winCount: Math.max(0, data.winCount - wins),
    lastPlayedAt: lastPlayedAt ?? FieldValue.delete(),
  });
}

// ─── User Library helpers ─────────────────────────────────────────────────────

/**
 * Upserts the user's library entry for a game.
 * `snap` must be fetched in Phase 1.
 * `gameId` is derived from ref.id.
 *
 * - No existing document: creates with firstPlayedAt = now.
 * - Existing document: increments counters; lastPlayedAt only moves forward.
 *   firstPlayedAt is never overwritten once set.
 *
 * A pre-fetched snapshot is required because Firestore merge has no
 * "set field only if absent" operation — existence must be checked explicitly.
 */
export function upsertUserLibrary(
  tx: Transaction,
  ref: DocumentReference,
  snap: DocumentSnapshot,
  gameName: string,
  isWinner: boolean,
  playedAt: Timestamp
): void {
  if (!snap.exists) {
    tx.set(ref, {
      gameId: ref.id,
      gameName,
      playCount: 1,
      winCount: isWinner ? 1 : 0,
      firstPlayedAt: playedAt,
      lastPlayedAt: playedAt,
      isOwned: false,
    });
    return;
  }

  const data = snap.data() as UserLibraryDocument;
  tx.update(ref, {
    gameName,
    playCount: FieldValue.increment(1),
    winCount: FieldValue.increment(isWinner ? 1 : 0),
    lastPlayedAt: laterOf(data.lastPlayedAt, playedAt),
    ...(!data.firstPlayedAt && { firstPlayedAt: playedAt }),
  });
}

/**
 * Decrements the user's library entry for a game by pre-computed counts.
 * `count` = number of plays being removed; `wins` = number of those that were wins.
 * `snap` must be fetched in Phase 1. Values are clamped at 0.
 *
 * When playCount reaches 0: deletes the document entirely.
 * When plays remain: decrements counters and sets `lastPlayedAt` to the latest left.
 * No-op if the document does not exist.
 */
export function decrementUserLibrary(
  tx: Transaction,
  ref: DocumentReference,
  snap: DocumentSnapshot,
  count: number,
  wins: number,
  lastPlayedAt: Timestamp | undefined
): void {
  if (!snap.exists) return;

  const data = snap.data() as UserLibraryDocument;
  const newPlayCount = Math.max(0, data.playCount - count);
  const newWinCount  = Math.max(0, data.winCount - wins);

  if (newPlayCount === 0) {
    tx.delete(ref);
    return;
  }

  tx.update(ref, {
    playCount: newPlayCount,
    winCount: newWinCount,
    lastPlayedAt: lastPlayedAt ?? FieldValue.delete(),
  });
}
