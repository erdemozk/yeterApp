module.exports = {
  root: true,
  extends: '@react-native',
  overrides: [
    {
      // The seeded random generator and the hash split are bit arithmetic.
      files: ['ml/**/*.js'],
      rules: { 'no-bitwise': 'off' },
    },
  ],
};
