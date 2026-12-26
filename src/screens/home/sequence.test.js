import createSequence from './sequence';

test('drops a result that arrives after a newer one', async () => {
  const run = createSequence();
  const apply = jest.fn();
  let finishOld;
  const old = run(() => new Promise(resolve => (finishOld = resolve)), apply);
  await run(async () => 'new', apply);
  finishOld('old');

  expect(await old).toBe('old');
  expect(apply.mock.calls).toEqual([['new']]);
});

test('a failed request does not block the next one', async () => {
  const run = createSequence();
  const apply = jest.fn();
  await expect(
    run(async () => {
      throw new Error('failed');
    }, apply),
  ).rejects.toThrow('failed');
  await run(async () => 'next', apply);

  expect(apply.mock.calls).toEqual([['next']]);
});
