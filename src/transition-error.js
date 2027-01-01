// Only declared domain rejections belong in an observed transition table.
// Bugs and malformed contracts must reach the caller, regardless of wording.
export class TransitionError extends Error {
  constructor(message, label = message) {
    super(message);
    this.label = label;
  }
}

export class ScheduleRequired extends TransitionError {
  constructor(id) {
    super('Explicit arrival schedule required at ' + id, 'Order required');
  }
}
