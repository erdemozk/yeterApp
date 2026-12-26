// Runs async requests and applies their results in the order the requests were
// made: a result that arrives after a newer one was applied is dropped.
const createSequence = () => {
  let issued = 0;
  let applied = 0;

  return async (request, apply) => {
    const ticket = ++issued;
    const result = await request();
    if (ticket > applied) {
      applied = ticket;
      apply(result);
    }
    return result;
  };
};

export default createSequence;
