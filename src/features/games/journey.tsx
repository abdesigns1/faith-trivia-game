export type Journey = { sessions: string[]; best: number; modes: string[] };

export const emptyJourney: Journey = { sessions: [], best: 0, modes: [] };

export function milestones(journey: Journey) {
  return [
    { name: "First spark", goal: "Finish your first game", done: journey.sessions.length >= 1 },
    { name: "Bright mind", goal: "Score 500 points in one run", done: journey.best >= 500 },
    {
      name: "Faith explorer",
      goal: "Finish three games across both Bible modes",
      done: journey.sessions.length >= 3 && journey.modes.length >= 2,
    },
  ];
}

export function newlyUnlockedMilestones(before: Journey, after: Journey) {
  const previous = milestones(before);
  return milestones(after)
    .filter((stage, index) => stage.done && !previous[index].done)
    .map((stage) => stage.name);
}

export function recordJourney(current: Journey, id: string, score: number, mode: string): Journey {
  if (current.sessions.includes(id)) return current;
  return {
    sessions: [...current.sessions, id],
    best: Math.max(current.best, score),
    modes: [...new Set([...current.modes, mode])],
  };
}

export function JourneyView({ journey }: { journey: Journey }) {
  const stages = milestones(journey);
  return (
    <section className="panel journey-panel" aria-label="Your challenge path">
      <span className="eyebrow">YOUR JOURNEY</span>
      <h2>Follow the faith path</h2>
      <p>Play toward each milestone. Progress stays on this browser while testing locally.</p>
      <ol className="journey-list">
        {stages.map((stage, index) => (
          <li key={stage.name} className={stage.done ? "done" : ""}>
            <span className="journey-marker">{stage.done ? "✓" : index + 1}</span>
            <span>
              <strong>{stage.name}</strong>
              <small>{stage.goal}</small>
            </span>
          </li>
        ))}
      </ol>
    </section>
  );
}
