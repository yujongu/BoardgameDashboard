/**
 * lastPlayedAt must be the date of the latest play, whatever order plays are
 * saved, edited or deleted in.
 */

import { Timestamp } from "firebase-admin/firestore";
import { clearDb, getGameStats, getLibrary, getStats } from "./setup";
import {
  callCreatePlay,
  callDeletePlay,
  callUpdatePlay,
} from "./helpers/callables";

const CHESS = { gameId: "chess", gameName: "Chess" };
const CATAN = { gameId: "catan", gameName: "Catan" };
const JAN = "2024-01-10T10:00:00.000Z";
const FEB = "2024-02-10T10:00:00.000Z";
const MAR = "2024-03-10T10:00:00.000Z";
const ALICE = { userId: "u1", name: "Alice", isWinner: true };
const BOB = { userId: "u2", name: "Bob", isWinner: false };

async function create(
  game: { gameId: string; gameName: string },
  playedAt: string,
  participants = [ALICE]
): Promise<string> {
  const { playId } = await callCreatePlay({ ...game, playedAt, participants }, "u1");
  return playId;
}

const iso = (doc: Record<string, unknown> | null) =>
  (doc?.lastPlayedAt as Timestamp | undefined)?.toDate().toISOString();

/** The three stored dates: lifetime, per-game stats, library. */
async function dates(userId: string, gameId: string) {
  return [
    iso(await getStats(userId)),
    iso(await getGameStats(userId, gameId)),
    iso(await getLibrary(userId, gameId)),
  ];
}

describe("lastPlayedAt", () => {
  afterEach(clearDb);

  it("create — an older play saved later does not move the date back", async () => {
    await create(CHESS, MAR);
    await create(CHESS, JAN);
    expect(await dates("u1", "chess")).toEqual([MAR, MAR, MAR]);
  });

  it("create — a newer play moves the date forward", async () => {
    await create(CHESS, JAN);
    await create(CHESS, MAR);
    expect(await dates("u1", "chess")).toEqual([MAR, MAR, MAR]);
  });

  it("create — an older co-op session keeps the lifetime date", async () => {
    await create(CHESS, MAR);
    await callCreatePlay(
      {
        gameId: "pandemic",
        gameName: "Pandemic",
        playedAt: JAN,
        participants: [{ ...ALICE, isWinner: false }],
        mode: "coop",
        outcome: "win",
      },
      "u1"
    );
    expect(iso(await getStats("u1"))).toBe(MAR);
  });

  it("delete — falls back to the latest play left, per game and overall", async () => {
    await create(CHESS, JAN);
    await create(CATAN, FEB);
    const latest = await create(CHESS, MAR);
    await callDeletePlay(latest, "u1");
    expect(await dates("u1", "chess")).toEqual([FEB, JAN, JAN]);
  });

  it("delete — an older play leaves the date alone", async () => {
    const old = await create(CHESS, JAN);
    await create(CHESS, MAR);
    await callDeletePlay(old, "u1");
    expect(await dates("u1", "chess")).toEqual([MAR, MAR, MAR]);
  });

  it("delete — the only play leaves no date", async () => {
    const only = await create(CHESS, JAN);
    await callDeletePlay(only, "u1");
    expect(await dates("u1", "chess")).toEqual([undefined, undefined, undefined]);
  });

  it("delete — a co-op session falls back too", async () => {
    await create(CHESS, JAN);
    const { playId } = await callCreatePlay(
      {
        gameId: "pandemic",
        gameName: "Pandemic",
        playedAt: MAR,
        participants: [{ ...ALICE, isWinner: false }],
        mode: "coop",
        outcome: "win",
      },
      "u1"
    );
    await callDeletePlay(playId, "u1");
    expect(iso(await getStats("u1"))).toBe(JAN);
  });

  it("update — changing only the date moves it, forward and back", async () => {
    await create(CHESS, FEB);
    const playId = await create(CHESS, JAN);
    const edit = { playId, ...CHESS, participants: [ALICE] };

    await callUpdatePlay({ ...edit, playedAt: MAR }, "u1");
    expect(await dates("u1", "chess")).toEqual([MAR, MAR, MAR]);

    await callUpdatePlay({ ...edit, playedAt: JAN }, "u1");
    expect(await dates("u1", "chess")).toEqual([FEB, FEB, FEB]);
  });

  it("update — a removed player does not get the play's date", async () => {
    await create(CHESS, JAN, [ALICE, BOB]);
    const playId = await create(CHESS, MAR, [ALICE, BOB]);
    await callUpdatePlay(
      { playId, ...CHESS, playedAt: MAR, participants: [ALICE] },
      "u1"
    );
    expect(await dates("u1", "chess")).toEqual([MAR, MAR, MAR]);
    expect(await dates("u2", "chess")).toEqual([JAN, JAN, JAN]);
  });

  it("update — switching the game dates both games", async () => {
    await create(CHESS, JAN);
    const playId = await create(CHESS, MAR);
    await callUpdatePlay(
      { playId, ...CATAN, playedAt: MAR, participants: [ALICE] },
      "u1"
    );
    expect(await dates("u1", "chess")).toEqual([MAR, JAN, JAN]);
    expect(await dates("u1", "catan")).toEqual([MAR, MAR, MAR]);
  });
});
