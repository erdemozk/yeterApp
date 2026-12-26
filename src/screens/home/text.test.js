import { fold, lowercase } from './text';

test('lowercase turns the Turkish İ into a plain i', () => {
  expect('BAHİS'.toLowerCase()).not.toBe('bahis');
  expect(lowercase('BAHİS')).toBe('bahis');
  expect(lowercase('I\u0307stek')).toBe('istek');
  expect(lowercase('ÇEKILIŞ')).toBe('çekiliş');
});

test('fold ignores case and accents, composed or not', () => {
  expect(fold('ÇEKİLİŞ')).toBe('cekilis');
  expect(fold('çekiliş'.normalize('NFD'))).toBe('cekilis');
  expect(fold('Iğdır Kâr Ödülü')).toBe('igdir kar odulu');
});
