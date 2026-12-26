const PLAIN_LETTERS = {
  ç: 'c',
  ğ: 'g',
  ı: 'i',
  ö: 'o',
  ş: 's',
  ü: 'u',
  â: 'a',
  î: 'i',
  û: 'u',
};

// toLowerCase() turns "İ" into "i" plus a combining dot (U+0307), which looks
// like "i" but never equals it. Drop that dot instead of relying on Hermes for
// locale-aware lowercasing.
export const lowercase = text => text.toLowerCase().replace(/i\u0307/g, 'i');

// For search only: "ÇEKİLİŞ" and "cekilis" both become "cekilis".
export const fold = text =>
  lowercase(text)
    .replace(/[\u0300-\u036f]/g, '')
    .replace(/[çğıöşüâîû]/g, letter => PLAIN_LETTERS[letter]);
