import { Suspense } from "react";
import { HomeController } from "@/features/app/home-controller";

async function JoinRoomContent({ params }: { params: Promise<{ code: string }> }) {
  const { code } = await params;
  return <HomeController initialInviteCode={code.toUpperCase()} />;
}

export default function JoinRoomPage({ params }: { params: Promise<{ code: string }> }) {
  return (
    <Suspense fallback={<main className="app-shell" />}>
      <JoinRoomContent params={params} />
    </Suspense>
  );
}
