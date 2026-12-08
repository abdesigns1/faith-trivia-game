import { randomUUID } from "node:crypto";
import { networkInterfaces } from "node:os";
import { NextRequest, NextResponse } from "next/server";
import { runLocalCommand } from "@/lib/local-game/engine";

export function GET() {
  if (process.env.NODE_ENV !== "development") return NextResponse.json({}, { status: 503 });
  const interfaces = Object.values(networkInterfaces()).flat();
  const address = interfaces.find(
    (item) => item?.family === "IPv4" && !item.internal && !item.address.startsWith("169.254."),
  )?.address;
  return NextResponse.json({ address: address ?? null });
}

export async function POST(request: NextRequest) {
  if (process.env.NODE_ENV !== "development") {
    return NextResponse.json(
      { error: "Local game testing is available only on localhost." },
      { status: 503 },
    );
  }
  const origin = request.headers.get("origin");
  const host = request.headers.get("host");
  if (origin && (!host || new URL(origin).host !== host)) {
    return NextResponse.json({ error: "Invalid request origin." }, { status: 403 });
  }
  try {
    const input = await request.json();
    if (!input || typeof input !== "object" || Array.isArray(input))
      throw new Error("Invalid request.");
    const existing = request.cookies.get("faith-trivia-local-player")?.value;
    const identity = existing && /^[0-9a-f-]{36}$/.test(existing) ? existing : randomUUID();
    const result = runLocalCommand(identity, input);
    const response = NextResponse.json(result);
    if (!existing)
      response.cookies.set("faith-trivia-local-player", identity, {
        httpOnly: true,
        sameSite: "strict",
        secure: false,
        maxAge: 60 * 60 * 24 * 7,
        path: "/",
      });
    return response;
  } catch (error) {
    return NextResponse.json(
      { error: error instanceof Error ? error.message : "Game unavailable." },
      { status: 400 },
    );
  }
}
