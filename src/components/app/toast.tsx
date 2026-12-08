export function Toast({ message, onDismiss }: { message: string; onDismiss: () => void }) {
  if (!message) return null;
  return (
    <div className="toast" role="alert">
      <span>{message}</span>
      <button onClick={onDismiss} aria-label="Dismiss message">
        ×
      </button>
    </div>
  );
}
