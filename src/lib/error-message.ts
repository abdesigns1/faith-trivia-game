export function errorMessage(error: unknown): string {
  const message =
    error && typeof error === "object" && "message" in error && typeof error.message === "string"
      ? error.message
      : String(error);

  if (message.includes("Anonymous sign-ins are disabled")) {
    return "Quick Play is unavailable while guest sign-ins are disabled. You can create an account to play.";
  }
  if (message.includes("ROUND_CLOSED")) return "Time is up. Loading the answer…";
  if (message.includes("That room code is invalid or expired."))
    return "This room is no longer available. Ask the host for a new invite link.";
  if (message.includes("Email not confirmed")) return "Confirm your email, then sign in.";
  if (message.includes("Invalid login credentials")) return "Email or password is incorrect.";
  if (message.includes("email address is already registered"))
    return "That email already has an account. Sign in to it instead.";
  return message.replace(/_/g, " ");
}
