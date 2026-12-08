import type { CSSProperties } from "react";

const pieces = [
  [-170, -92, 295, "#48e6ee"],
  [-112, -145, -250, "#ffe266"],
  [-42, -165, 185, "#ffffff"],
  [52, -160, 215, "#60eac0"],
  [126, -122, -295, "#ffd04a"],
  [178, -68, 280, "#75dcff"],
  [-186, 12, -260, "#ffe266"],
  [-155, 85, 245, "#60eac0"],
  [-72, 118, -190, "#ffffff"],
  [74, 114, 320, "#48e6ee"],
  [154, 76, -210, "#ffe266"],
  [188, 10, 260, "#ffffff"],
] as const;

export function ResultCelebration() {
  return (
    <div className="result-celebration" aria-hidden="true">
      <span className="celebration-halo" />
      {pieces.map(([x, y, spin, color], index) => (
        <span
          className="confetti-piece"
          key={index}
          style={
            {
              "--x": `${x}px`,
              "--y": `${y}px`,
              "--spin": `${spin}deg`,
              "--piece-color": color,
              "--delay": `${(index % 3) * 55}ms`,
            } as CSSProperties
          }
        />
      ))}
    </div>
  );
}
