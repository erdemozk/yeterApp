import { en, tr } from './strings';

const placeholders = text => (text.match(/{\w+}/g) || []).sort();

test('both languages define the same keys', () => {
  expect(Object.keys(tr).sort()).toEqual(Object.keys(en).sort());
});

test('translations keep the same placeholders', () => {
  Object.keys(en).forEach(key => {
    expect([key, placeholders(tr[key])]).toEqual([key, placeholders(en[key])]);
  });
});
